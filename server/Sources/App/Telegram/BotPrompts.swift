import EntryReader
import Foundation
import Logging
import PostgresNIO

/// Asks whoever turned that on: “What did you have for lunch?”, and two hours after they ate, “How did lunch sit?” Each
/// of them once for a meal. The rules are in `product/telegram.md`.
struct BotPrompts: Sendable {
    var diary: DatabaseDiary
    var words: Replies.Telegram
    /// Gives back the number of the message.
    var send: @Sendable (BotMessage, Int64) async throws -> Int64?
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// How long after the time they set it asks what they had.
    static let wait: Double = 30 * 60
    /// How long after they ate it asks how that sat.
    static let waitAfterAMeal: Double = 2 * 60 * 60
    /// If it can't ask in this time, it leaves the meal out: the server was down, or an entry wasn't sorted yet.
    static let atMost: Double = 60 * 60
    /// Whatever they wrote this long before a mealtime was about it.
    static let before: Double = 2 * 60 * 60
    static let daysWithoutAnAnswer = 3

    /// Someone who turned questions on.
    private struct Asked {
        var person: UUID
        var timeZone: TimeZone
        var mealtimes: Mealtimes
        var meals: [Mealtimes.Meal]
        /// Since when it asks at mealtimes.
        var since: Date?
        var sinceAfterMeals: Date?
    }

    private enum Claimed {
        case question(BotPrompt, chat: Int64)
        /// They haven't answered for three days. Now the questions at mealtimes are off.
        case lastMessage(chat: Int64)
    }

    func askWhoIsDue() async {
        do {
            for asked in try await whoIsAsked() where !Task.isCancelled {
                if let claimed = try await claimAtMealtime(for: asked, at: now()) { try await ask(claimed, asked) }
                if let claimed = try await claimAfterAMeal(for: asked, at: now()) { try await ask(claimed, asked) }
            }
        } catch where !Task.isCancelled {
            diary.logger.error("Could not ask about meals", metadata: ["why": "\(nameForLog(error))"])
        } catch {}
    }

    private func ask(_ claimed: Claimed, _ asked: Asked) async throws {
        do {
            switch claimed {
            case .question(let question, let chat):
                let noMeal = BotCall.Button(text: words.noMeal, callback_data: MealButton.noMeal(question).data)
                let message = BotMessage(text: words.text(of: question), buttons: question.isAfter ? [] : [[noMeal]])
                try await save(try await send(message, chat), of: question, for: asked.person)
                diary.logger.info("Asked about a meal")
            case .lastMessage(let chat):
                let askAgain = MealButton.ask(atMealtimes: true, afterMeals: false)
                let message = BotMessage(
                    text: words.wentQuiet, buttons: [[.init(text: words.askAgain, callback_data: askAgain.data)]])
                _ = try await send(message, chat)
                diary.logger.info("Stopped asking about meals")
            }
        } catch {
            if TelegramProblem.isBusy(error) { try await giveBack(claimed, for: asked) }
            diary.logger.warning("Could not ask about a meal", metadata: ["why": "\(TelegramProblem.reason(for: error))"])
        }
    }

    // MARK: Who is due

    /// This is for everyone at once and shows nobody anything, so it names no user.
    private func whoIsAsked() async throws -> [Asked] {
        try await diary.postgres.query(
            """
            SELECT id, time_zone, \(unescaped: Mealtimes.columns), meals_not_asked, mealtime_questions_since,
              after_meal_questions_since
            FROM users JOIN telegram_links ON user_id = id
            WHERE coalesce(mealtime_questions_since, after_meal_questions_since) IS NOT NULL AND chat IS NOT NULL
            ORDER BY id
            """,
            logger: diary.logger
        ).collect().map { row in
            let (id, zone, breakfast, lunch, dinner, notAsked, since, sinceAfterMeals) = try row.decode(
                (UUID, String, Int?, Int?, Int?, [String], Date?, Date?).self
            )
            return Asked(
                person: id, timeZone: TimeZone(identifier: zone) ?? .gmt,
                mealtimes: Mealtimes(breakfast: breakfast, lunch: lunch, dinner: dinner),
                meals: Mealtimes.Meal.allCases.filter { !notAsked.contains($0.rawValue) }, since: since,
                sinceAfterMeals: sinceAfterMeals)
        }
    }

    /// The question whose time it is, and the mealtime it is about. A late dinner can be the one of yesterday.
    private func mealtime(of asked: Asked, since: Date, at now: Date) -> (BotPrompt, Date)? {
        let oneDay: Double = 24 * 60 * 60
        let days = [now.addingTimeInterval(-oneDay), now].map { day(of: $0, in: asked.timeZone) }
        return days.flatMap { day in asked.meals.map { BotPrompt(meal: $0, day: day) } }
            .compactMap { question in
                moment(on: question.day, at: asked.mealtimes[question.meal], in: asked.timeZone).map { (question, $0) }
            }
            .filter { _, mealtime in
                let start = mealtime.addingTimeInterval(Self.wait)
                // Whoever turns them on at 12:45 isn't asked about lunch any more.
                return start >= since && start <= now && now < start.addingTimeInterval(Self.atMost)
            }
            .max { $0.1 < $1.1 }
    }

    // MARK: The right to ask, for one server only

    /// Nil when the question is asked already, and when it shouldn't be.
    private func claimAtMealtime(for asked: Asked, at now: Date) async throws -> Claimed? {
        guard let since = asked.since, let (question, mealtime) = mealtime(of: asked, since: since, at: now)
        else { return nil }
        let person = asked.person
        return try await diary.postgres.withTransaction(logger: diary.logger) { connection -> Claimed? in
            func first(_ query: PostgresQuery) async throws -> PostgresRow? {
                try await connection.query(query, logger: diary.logger).collect().first
            }
            guard let chat = try await lock(person, wants: "mealtime_questions_since", at: now, on: connection)
            else { return nil }
            let hasWritten = try await first(
                """
                SELECT 1 FROM entries WHERE user_id = \(person)
                  AND written_at >= \(mealtime.addingTimeInterval(-Self.before))
                  -- How lunch sat says nothing about dinner.
                  AND (asked_after IS NULL OR EXISTS (SELECT FROM meals WHERE entry_id = entries.id))
                LIMIT 1
                """) != nil
            guard !hasWritten else { return nil }
            let daysWithoutAnAnswer = try await first(
                """
                SELECT count(DISTINCT day) FROM bot_prompts
                WHERE user_id = \(person) AND eaten_at IS NULL AND day < \(question.day)::date AND asked_at >= \(since)
                  AND NOT EXISTS (SELECT FROM entries WHERE user_id = \(person) AND written_at >= asked_at)
                """)?.decode(Int.self) ?? 0
            guard daysWithoutAnAnswer < Self.daysWithoutAnAnswer else {
                _ = try await first("UPDATE telegram_links SET mealtime_questions_since = NULL WHERE user_id = \(person)")
                return .lastMessage(chat: chat)
            }
            return try await isNew(question, for: person, at: now, on: connection) ? .question(question, chat: chat) : nil
        }
    }

    /// Nil when no meal was two hours ago, when each of them is asked about already, and when it shouldn't be.
    private func claimAfterAMeal(for asked: Asked, at now: Date) async throws -> Claimed? {
        // Like the weekly summary, it doesn't come at night.
        guard let since = asked.sinceAfterMeals,
            SummaryMessages.hours.contains(minutes(of: now, in: asked.timeZone))
        else { return nil }
        let person = asked.person, latest = now.addingTimeInterval(-Self.waitAfterAMeal)
        return try await diary.postgres.withTransaction(logger: diary.logger) { connection -> Claimed? in
            guard let chat = try await lock(person, wants: "after_meal_questions_since", at: now, on: connection)
            else { return nil }
            let meals = try await connection.query(
                """
                SELECT eaten_at, meals.day::text, meals.time_zone FROM meals JOIN entries ON entries.id = entry_id
                WHERE user_id = \(person)
                  AND eaten_at > \(latest.addingTimeInterval(-Self.atMost)) AND eaten_at <= \(latest)
                  AND eaten_at >= \(since.addingTimeInterval(-Self.waitAfterAMeal))
                  -- They wrote about it before the bot would have asked, and not yet how it sat.
                  AND written_at <= eaten_at + \(Self.waitAfterAMeal) * interval '1 second'
                  AND NOT EXISTS (SELECT FROM feelings WHERE meal_id = meals.id AND felt_at > eaten_at)
                  -- Whoever felt dizzy or threw up since then has told us.
                  AND NOT EXISTS (
                    SELECT FROM entries AS since WHERE since.user_id = \(person)
                      AND (since.id = entry_id OR since.written_at >= eaten_at)
                      AND since.safety <> \(EntryReading.Safety.allClear.rawValue)
                  )
                ORDER BY eaten_at, meals.id
                """,
                logger: diary.logger
            ).collect()
            for meal in meals {
                let (eatenAt, day, zone) = try meal.decode((Date, String, String).self)
                let clock = minutes(of: eatenAt, in: TimeZone(identifier: zone) ?? .gmt)
                // The bot doesn't ask about a snack.
                guard let meal = asked.mealtimes.meal(at: clock) else { continue }
                let question = BotPrompt(meal: meal, day: day, eatenAt: eatenAt)
                if try await isNew(question, for: person, at: now, on: connection) {
                    return .question(question, chat: chat)
                }
            }
            return nil
        }
    }

    /// Sorting an entry takes the same lock. So if there is something serious in one, we know it by now, or the entry
    /// still waits.
    ///
    /// - Parameter wants: the column that says since when they want this kind of question.
    /// - Returns: their chat. Nil when the bot shouldn't ask them anything now.
    private func lock(
        _ person: UUID, wants: String, at now: Date, on connection: PostgresConnection
    ) async throws -> Int64? {
        let chat = try await connection.query(
            """
            SELECT chat FROM users JOIN telegram_links ON user_id = id
            WHERE id = \(person) AND chat IS NOT NULL AND \(unescaped: wants) IS NOT NULL
            FOR NO KEY UPDATE
            """,
            logger: diary.logger
        ).collect().first?.decode(Int64.self)
        guard let chat, try await !diary.isHardTime(for: person, at: now, on: connection) else { return nil }
        let isSorting = try await !connection.query(
            "SELECT 1 FROM entries WHERE user_id = \(person) AND state = 'waiting' LIMIT 1", logger: diary.logger
        ).collect().isEmpty
        return isSorting ? nil : chat
    }

    /// Writes down that it asks, before it does.
    private func isNew(
        _ question: BotPrompt, for person: UUID, at now: Date, on connection: PostgresConnection
    ) async throws -> Bool {
        try await !connection.query(
            """
            INSERT INTO bot_prompts (user_id, day, meal, asked_at, eaten_at)
            VALUES (\(person), \(question.day)::date, \(question.meal.rawValue), \(now), \(question.eatenAt))
            ON CONFLICT DO NOTHING RETURNING 1
            """,
            logger: diary.logger
        ).collect().isEmpty
    }

    // MARK: Afterwards

    /// So we know which question a reply is about.
    private func save(_ message: Int64?, of question: BotPrompt, for person: UUID) async throws {
        try await diary.postgres.query(
            """
            UPDATE bot_prompts SET message = \(message)
            WHERE user_id = \(person) AND day = \(question.day)::date AND meal = \(question.meal.rawValue)
              AND (eaten_at IS NOT NULL) = \(question.isAfter)
            """,
            logger: diary.logger
        )
    }

    /// It surely didn't arrive, so the next try can come five minutes later.
    private func giveBack(_ claimed: Claimed, for asked: Asked) async throws {
        let query: PostgresQuery =
            switch claimed {
            case .question(let question, _):
                """
                DELETE FROM bot_prompts
                WHERE user_id = \(asked.person) AND day = \(question.day)::date AND meal = \(question.meal.rawValue)
                  AND (eaten_at IS NOT NULL) = \(question.isAfter)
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
