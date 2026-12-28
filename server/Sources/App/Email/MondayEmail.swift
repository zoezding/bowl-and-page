import Foundation
import Hummingbird
import Logging
import PostgresNIO

/// The secret part of the link that stops the email on Mondays. That is all it can do, and we write it into every one
/// of them. So the database has the key itself, and not only its hash.
typealias EmailKey = InviteCode

/// Tells whoever wants it by email that last week is ready to read, and nothing about what is in it. Once, on Monday
/// between 7:00 and 22:00 where they are.
struct MondayEmails: Sendable {
    var diary: DatabaseDiary
    var words: Replies.Email
    /// Of our site, for the links.
    var siteAddress: String
    /// False when nothing in the week is counted. Then there is no summary, and no email either.
    var isReady: @Sendable (Week) -> Bool
    /// The text is the one that `Resend` wants, so that it only arrives once.
    var send: @Sendable (Email, String) async throws -> Void
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    func sendLastWeek(to person: DatabaseDiary.Person) async throws {
        let now = now()
        guard SummaryMessages.isTime(now, in: person.timeZone),
            let week = try await diary.lastWeek(of: person, at: now), isReady(week)
        else { return }
        let monday = week.days[0].date
        guard let (address, key) = try await claim(monday, of: person.id, at: now) else { return }
        let email = words.email(to: address, about: week.days.map(\.date), key: key, siteAddress: siteAddress)
        do {
            try await send(email, "\(monday)-\(key)")
            diary.logger.info("Sent an email")
        } catch {
            // It may have arrived all the same. The next try can't bring a second one.
            if ResendProblem.canPass(error) { try await giveBack(monday, of: person.id, at: now) }
            // An error reaches Zoe.
            diary.logger.log(
                level: ResendProblem.isOursToFix(error) ? .error : .warning, "Could not send an email",
                metadata: ["why": "\(ResendProblem.reason(for: error))"])
        }
    }

    /// Where it goes and the key for its link, for one server only. Nil when they don't want one, when it was sent
    /// already, and in a hard time.
    private func claim(
        _ monday: String, of person: UUID, at now: Date
    ) async throws -> (address: String, key: String)? {
        try await diary.postgres.withTransaction(logger: diary.logger) { connection -> (String, String)? in
            guard try await !diary.isHardTime(for: person, at: now, on: connection) else { return nil }
            return try await connection.query(
                """
                WITH claimed AS (
                  INSERT INTO weekly_summaries AS theirs (user_id, monday, emailed_at)
                  SELECT id, \(monday)::date, \(now)::timestamptz
                  FROM users WHERE id = \(person) AND monday_email_since IS NOT NULL AND email IS NOT NULL
                  ON CONFLICT (user_id, monday) DO UPDATE SET emailed_at = excluded.emailed_at
                    WHERE theirs.emailed_at IS NULL
                  RETURNING user_id
                )
                SELECT email, monday_email_key FROM users JOIN claimed ON user_id = id
                """,
                logger: diary.logger
            ).collect().first?.decode((String, String).self)
        }
    }

    private func giveBack(_ monday: String, of person: UUID, at now: Date) async throws {
        try await diary.postgres.query(
            """
            UPDATE weekly_summaries SET emailed_at = NULL
            WHERE user_id = \(person) AND monday = \(monday)::date AND emailed_at = \(now)
            """,
            logger: diary.logger
        )
    }
}

extension Replies.Email {
    /// - Parameter days: all seven of the week.
    func email(to address: String, about days: [String], key: String, siteAddress: String) -> Email {
        let wayOut = "\(siteAddress)/emails/stop/\(key)"
        return Email(
            to: address, subject: subject,
            text: """
                \(ready.replacing("{week}", with: nameOfWeek(days)))
                \(siteAddress)/week/\(days[0])

                \(stop)
                \(wayOut)

                """,
            // With these two, a mail program has a button for it: https://www.rfc-editor.org/rfc/rfc8058
            headers: ["List-Unsubscribe": "<\(wayOut)>", "List-Unsubscribe-Post": "List-Unsubscribe=One-Click"]
        )
    }
}

extension DatabaseDiary {
    /// The key says who they are, because they needn't be signed in.
    func stopMondayEmail(with key: EmailKey) async throws -> Bool {
        try await !postgres.query(
            "UPDATE users SET monday_email_since = NULL WHERE monday_email_key = \(key.text) RETURNING 1",
            logger: logger
        ).collect().isEmpty
    }
}

/// The way out of the email on Mondays. Opening the link only shows a page with a button, because some mail programs
/// open every link to check it. The button asks for this, and so does the one of a mail program. So it doesn't have to
/// come from a page of ours, and there is no cookie: the key is all that counts.
func addWayOutOfEmails(to router: some RouterMethods<AppRequestContext>, diary: any Diary) {
    router.post("/emails/stop/{key}") { _, context -> Response in
        guard let key = context.parameters.get("key").flatMap({ EmailKey($0) }),
            try await diary.stopMondayEmail(with: key)
        else {
            throw HTTPError(.notFound)
        }
        return Response(status: .ok)
    }
}
