import EntryReader
import Foundation
import Logging
import PostgresNIO

/// Asks at mealtimes whoever turned that on: “What did you have for lunch?” Each meal once, and only while they answer.
/// The rules are in `product/telegram.md`.
struct MealtimeQuestions: Sendable {
    var diary: DatabaseDiary
    var words: Replies.Telegram
    /// Gives back the number of the message.
    var send: @Sendable (BotMessage, Int64) async throws -> Int64?
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// How long after the time they set it asks.
    static let wait: Double = 30 * 60
    /// If it can't ask in this time, it leaves the meal out: the server was down, or an entry wasn't sorted yet.
    static let atMost: Double = 60 * 60
    /// Whatever they wrote this long before a mealtime was about it.
    static let before: Double = 2 * 60 * 60
    static let daysWithoutAnAnswer = 3

    /// Someone who turned the questions on.
    private struct Asked {
        var person: UUID
        var timeZone: TimeZone
        var mealtimes: Mealtimes
        var meals: [Mealtimes.Meal]
        var since: Date
    }

    private enum Claimed {
        case question(chat: Int64)
        /// They haven't answered for three days. Now the questions are off.
        case lastMessage(chat: Int64)
    }

    func askWhoIsDue() async {
        do {
            for asked in try await whoIsAsked() where !Task.isCancelled {
                try await ask(asked)
            }
        } catch where !Task.isCancelled {
            diary.logger.error("Could not ask at mealtimes", metadata: ["why": "\(nameForLog(error))"])
        } catch {}
    }

    private func ask(_ asked: Asked) async throws {
        let now = now()
        guard let (question, mealtime) = due(for: asked, at: now),
            let claimed = try await claim(question, at: mealtime, for: asked, at: now)
        else { return }
        do {
            switch claimed {
            case .question(let chat):
                let message = BotMessage(
                    text: words.question(about: question.meal),
                    buttons: [[.init(text: words.noMeal, callback_data: MealButton.noMeal(question).data)]])
                try await save(try await send(message, chat), of: question, for: asked.person)
                diary.logger.info("Asked about a meal")
            case .lastMessage(let chat):
                let message = BotMessage(
                    text: words.wentQuiet, buttons: [[.init(text: words.askAgain, callback_data: MealButton.ask.data)]])
                _ = try await send(message, chat)
                diary.logger.info("Stopped asking about meals")
            }
        } catch {
            if TelegramProblem.isBusy(error) { try await giveBack(question, claimed, for: asked) }
            diary.logger.warning("Could not ask about a meal", metadata: ["why": "\(TelegramProblem.reason(for: error))"])
        }
    }

    /// The question whose time it is, and the mealtime it is about. A late dinner can be the one of yesterday.
    private func due(for asked: Asked, at now: Date) -> (MealtimeQuestion, Date)? {
        let oneDay: Double = 24 * 60 * 60
        let days = [now.addingTimeInterval(-oneDay), now].map { day(of: $0, in: asked.timeZone) }
        return days.flatMap { day in asked.meals.map { MealtimeQuestion(meal: $0, day: day) } }
            .compactMap { question in
                moment(on: question.day, at: asked.mealtimes[question.meal], in: asked.timeZone).map { (question, $0) }
            }
            .filter { _, mealtime in
                let start = mealtime.addingTimeInterval(Self.wait)
                // Whoever turns them on at 12:45 isn't asked about lunch any more.
                return start >= asked.since && start <= now && now < start.addingTimeInterval(Self.atMost)
            }
            .max { $0.1 < $1.1 }
    }

    // MARK: Steps

    /// This is for everyone at once and shows nobody anything, so it names no user.
    private func whoIsAsked() async throws -> [Asked] {
        try await diary.postgres.query(
            """
            SELECT id, time_zone, \(unescaped: Mealtimes.columns), meals_not_asked, mealtime_questions_since
            FROM users JOIN telegram_links ON user_id = id
            WHERE mealtime_questions_since IS NOT NULL AND chat IS NOT NULL AND badges_stopped_at IS NULL
            ORDER BY id
            """,
            logger: diary.logger
        ).collect().map { row in
            let (id, zone, breakfast, lunch, dinner, notAsked, since) = try row.decode(
                (UUID, String, Int?, Int?, Int?, [String], Date).self
            )
            return Asked(
                person: id, timeZone: TimeZone(identifier: zone) ?? .gmt,
                mealtimes: Mealtimes(breakfast: breakfast, lunch: lunch, dinner: dinner),
                meals: Mealtimes.Meal.allCases.filter { !notAsked.contains($0.rawValue) }, since: since)
        }
    }

    /// The right to ask, for one server only. Nil when the question is asked already, and when it shouldn't be.
    private func claim(
        _ question: MealtimeQuestion, at mealtime: Date, for asked: Asked, at now: Date
    ) async throws -> Claimed? {
        let person = asked.person
        return try await diary.postgres.withTransaction(logger: diary.logger) { connection -> Claimed? in
            func first(_ query: PostgresQuery) async throws -> PostgresRow? {
                try await connection.query(query, logger: diary.logger).collect().first
            }
            // Sorting an entry takes the same lock. So if there is something serious in one, we know it by now, or the
            // entry still waits.
            let chat = try await first(
                """
                SELECT chat FROM users JOIN telegram_links ON user_id = id
                WHERE id = \(person) AND chat IS NOT NULL AND mealtime_questions_since IS NOT NULL
                FOR NO KEY UPDATE
                """)?.decode(Int64.self)
            guard let chat, try await !diary.isHardTime(for: person, at: now, on: connection) else { return nil }
            let hasWritten = try await first(
                """
                SELECT 1 FROM entries WHERE user_id = \(person)
                  AND (written_at >= \(mealtime.addingTimeInterval(-Self.before)) OR state = 'waiting') LIMIT 1
                """) != nil
            guard !hasWritten else { return nil }
            let daysWithoutAnAnswer = try await first(
                """
                SELECT count(DISTINCT day) FROM bot_prompts
                WHERE user_id = \(person) AND day < \(question.day)::date AND asked_at >= \(asked.since)
                  AND NOT EXISTS (SELECT FROM entries WHERE user_id = \(person) AND written_at >= asked_at)
                """)?.decode(Int.self) ?? 0
            guard daysWithoutAnAnswer < Self.daysWithoutAnAnswer else {
                _ = try await first("UPDATE telegram_links SET mealtime_questions_since = NULL WHERE user_id = \(person)")
                return .lastMessage(chat: chat)
            }
            let isNew = try await first(
                """
                INSERT INTO bot_prompts (user_id, day, meal, asked_at)
                VALUES (\(person), \(question.day)::date, \(question.meal.rawValue), \(now))
                ON CONFLICT DO NOTHING RETURNING 1
                """) != nil
            return isNew ? .question(chat: chat) : nil
        }
    }

    /// So we know which question a reply is about.
    private func save(_ message: Int64?, of question: MealtimeQuestion, for person: UUID) async throws {
        try await diary.postgres.query(
            """
            UPDATE bot_prompts SET message = \(message)
            WHERE user_id = \(person) AND day = \(question.day)::date AND meal = \(question.meal.rawValue)
            """,
            logger: diary.logger
        )
    }

    /// It surely didn't arrive, so the next try can come five minutes later.
    private func giveBack(_ question: MealtimeQuestion, _ claimed: Claimed, for asked: Asked) async throws {
        let query: PostgresQuery =
            switch claimed {
            case .question:
                """
                DELETE FROM bot_prompts
                WHERE user_id = \(asked.person) AND day = \(question.day)::date AND meal = \(question.meal.rawValue)
                """
            case .lastMessage:
                """
                UPDATE telegram_links SET mealtime_questions_since = \(asked.since)
                WHERE user_id = \(asked.person) AND mealtime_questions_since IS NULL
                """
            }
        try await diary.postgres.query(query, logger: diary.logger)
    }
}
