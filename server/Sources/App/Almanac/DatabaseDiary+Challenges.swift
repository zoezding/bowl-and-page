import Foundation
import PostgresNIO

/// The challenge of each chapter, and its stamp. Only for someone who is signed in. For everyone else it's nil.
extension DatabaseDiary {
    func challenges(in browser: SessionToken, at now: Date) async throws -> [Challenge]? {
        try await postgres.withTransaction(logger: logger) { connection -> [Challenge]? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            return try await challenges(
                "SELECT \(unescaped: Challenge.columns) FROM page_stamps WHERE user_id = \(person.id) ORDER BY chapter",
                on: connection
            )
        }
    }

    func startChallenge(
        of chapter: Int, asking questions: [String], in browser: SessionToken, at now: Date
    ) async throws -> Challenge? {
        try await postgres.withTransaction(logger: logger) { connection -> Challenge? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            // What earned the stamp stays, and so does the stamp.
            return try await challenges(
                """
                INSERT INTO page_stamps (user_id, chapter, questions)
                VALUES (\(person.id), \(chapter), \(questions))
                ON CONFLICT (user_id, chapter) DO UPDATE SET questions = excluded.questions, answers = '{}'
                RETURNING \(unescaped: Challenge.columns)
                """,
                on: connection
            ).first
        }
    }

    func answerChallenge(
        of chapter: Int, _ question: String, isRight: Bool, in browser: SessionToken, at now: Date
    ) async throws -> AnsweredChallenge? {
        try await postgres.withTransaction(logger: logger) { connection -> AnsweredChallenge? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            // Two answers at the same moment wait for each other, and then the first one counts.
            let theirs = try await challenges(
                """
                SELECT \(unescaped: Challenge.columns) FROM page_stamps
                WHERE user_id = \(person.id) AND chapter = \(chapter) FOR UPDATE
                """,
                on: connection
            )
            guard var challenge = theirs.first, let wasRight = challenge.answer(question, isRight: isRight)
            else { return nil }
            try await connection.query(
                """
                UPDATE page_stamps SET answers = \(challenge.right), earned_with = \(challenge.earnedWith)
                WHERE user_id = \(person.id) AND chapter = \(chapter)
                """,
                logger: logger
            )
            return AnsweredChallenge(challenge: challenge, wasRight: wasRight)
        }
    }

    func stamp(
        _ chapter: Int, pressing press: Challenge.Press, in browser: SessionToken, from timeZone: TimeZone,
        at now: Date
    ) async throws -> Challenge? {
        try await postgres.withTransaction(logger: logger) { connection -> Challenge? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            let today = day(of: now, in: person.hasTicked ? person.timeZone : timeZone)
            return try await challenges(
                """
                UPDATE page_stamps SET force = \(press.force), angle = \(press.angle), across = \(press.across),
                  down = \(press.down), stamped_on = \(today)::date
                WHERE user_id = \(person.id) AND chapter = \(chapter) AND earned_with IS NOT NULL
                RETURNING \(unescaped: Challenge.columns)
                """,
                on: connection
            ).first
        }
    }

    private func challenges(
        _ query: PostgresQuery, on connection: PostgresConnection
    ) async throws -> [Challenge] {
        try await connection.query(query, logger: logger).collect().map { row in
            let (chapter, questions, answers, earnedWith, force, angle, across, down, date) = try row.decode(
                (Int, [String], [Bool], [Bool]?, Double?, Double?, Double?, Double?, String?).self
            )
            var challenge = Challenge(
                chapter: chapter, questions: questions, right: answers, earnedWith: earnedWith
            )
            if let force, let angle, let across, let down, let date {
                let press = Challenge.Press(force: force, angle: angle, across: across, down: down)
                challenge.stamp = Challenge.Stamp(press: press, date: date)
            }
            return challenge
        }
    }
}

extension Challenge {
    fileprivate static let columns =
        "chapter, questions, answers, earned_with, force, angle, across, down, stamped_on::text"
}
