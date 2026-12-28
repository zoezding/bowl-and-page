import EntryReader
import Foundation
import Logging
import PostgresNIO

/// Lets Claude word last week, for everyone who wrote in it, from 7:00 on Monday on, where they are.
///
/// The page never waits for this. Until there is a text, and whenever it doesn't match the facts any more, a week
/// has our own sentences. When this looks, and when it tries again, is in `architecture/jobs.md`.
struct WeekWriter: Sendable {
    var diary: DatabaseDiary
    var writer: any SummaryWriter
    var questions: QuestionPicker
    var sentences: WeekSentences
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// After midnight on Sunday, people still write about their evening.
    static let start: Double = 7 * 60 * 60
    /// Then someone can ask Claude about the same week again. No answer takes this long.
    static let secondsBetweenTries: Double = 55 * 60
    /// Each costs a cent, and our own sentences are fine too.
    static let mostThrownAway = 3

    private var postgres: PostgresClient { diary.postgres }
    private var logger: Logger { diary.logger }

    /// One after the other. When Claude or the database doesn't answer, the rest waits for the next time.
    func writeWhatIsDue() async {
        do {
            // Far enough for a week that ended up to a week ago.
            let fifteenDays: Double = 15 * 24 * 60 * 60
            let people = try await diary.whoWrote(since: now().addingTimeInterval(-fifteenDays))
            for person in people where !Task.isCancelled {
                try await writeLastWeek(of: person)
            }
        } catch where !Task.isCancelled {
            // An error reaches Zoe. Without Claude for a while, our own sentences do.
            let isOurs = (error as? ReadingError)?.isOursToFix ?? false
            logger.log(
                level: isOurs ? .error : .warning, "Could not let Claude word a week",
                metadata: ["why": "\(nameForLog(error))"])
        } catch {}
    }

    private func writeLastWeek(of person: DatabaseDiary.Person) async throws {
        guard let (week, facts) = try await lastWeek(of: person), sentences.counts(facts) != nil else { return }
        if let summary = week.summary, (try? sentences.pieces(of: summary, from: facts)) != nil { return }
        let monday = week.days[0].date
        guard try await claim(monday, of: person.id) else { return }
        do {
            let text = try await writer.write(about: sentences.list(facts)) { microdollars in
                await postgres.count(microdollars, at: now(), logger: logger)
            }
            // They may have undone an entry while Claude wrote about it.
            guard let latest = try await lastWeek(of: person) else { return }
            _ = try sentences.pieces(of: text, from: latest.facts)
            try await save(text, about: monday, of: person.id)
            logger.info("Claude worded a week")
        } catch let problem as SummaryProblem {
            try await throwAway(monday, of: person.id, because: problem.rawValue)
        } catch let error as ReadingError {
            // A refusal is free, so it doesn't count.
            if case .refusedRequest = error { throw error }
            try await throwAway(monday, of: person.id, because: nameForLog(error))
        }
    }

    /// Nil when nothing in it is counted.
    private func lastWeek(of person: DatabaseDiary.Person) async throws -> (week: Week, facts: WeekFacts)? {
        let week = try await diary.lastWeek(of: person, at: now().addingTimeInterval(-Self.start))
        guard let week, let facts = WeekFacts(week, questions: questions) else { return nil }
        return (week, facts)
    }

    /// PostgreSQL lets only one of two servers through here. A text that isn't true any more goes at once.
    private func claim(_ monday: String, of person: UUID) async throws -> Bool {
        let now = now()
        return try await !postgres.query(
            """
            INSERT INTO weekly_summaries AS theirs (user_id, monday, asked_at)
            VALUES (\(person), \(monday)::date, \(now))
            ON CONFLICT (user_id, monday) DO UPDATE SET words = NULL, asked_at = excluded.asked_at
              WHERE theirs.asked_at <= \(now.addingTimeInterval(-Self.secondsBetweenTries))
                AND theirs.thrown_away < \(Self.mostThrownAway)
            RETURNING 1
            """,
            logger: logger
        ).collect().isEmpty
    }

    /// Changes nothing when the row is gone, because they undid or changed an entry meanwhile.
    private func save(_ text: String, about monday: String, of person: UUID) async throws {
        try await postgres.query(
            "UPDATE weekly_summaries SET words = \(text) WHERE user_id = \(person) AND monday = \(monday)::date",
            logger: logger
        )
    }

    private func throwAway(_ monday: String, of person: UUID, because problem: String) async throws {
        try await postgres.query(
            """
            UPDATE weekly_summaries SET thrown_away = thrown_away + 1
            WHERE user_id = \(person) AND monday = \(monday)::date
            """,
            logger: logger
        )
        logger.warning("Threw away what Claude wrote about a week", metadata: ["why": "\(problem)"])
    }
}

extension PostgresConnection {
    /// Claude's text can quote what this entry calls a meal. So it goes before the entry does, or its words, and
    /// the job makes a new one of last week.
    func forgetSummaries(about entry: UUID, of person: UUID, logger: Logger) async throws {
        try await query(
            """
            DELETE FROM weekly_summaries WHERE user_id = \(person) AND monday IN (
              SELECT date_trunc('week', meals.day::timestamp)::date FROM meals JOIN entries ON entries.id = entry_id
              WHERE entry_id = \(entry) AND user_id = \(person)
            )
            """,
            logger: logger
        )
    }
}
