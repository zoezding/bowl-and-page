import Logging
import PostgresNIO

/// A seat that Zoe saved for a friend. Anyone who has the link can see all of it.
struct Invite: Equatable, Sendable {
    var name: String
    var line: String?
    /// Up to four foods they like, by their ids in `content/table.json`.
    var foods: [String] = []
    /// It belongs to a Google account.
    var isTaken = false
}

typealias FindInvite = @Sendable (InviteCode) async throws -> Invite?

extension PostgresClient {
    func save(_ invite: Invite, under code: InviteCode, logger: Logger) async throws {
        try await query(
            """
            INSERT INTO invites (code_hash, name, line, foods)
            VALUES (\(code.hash), \(invite.name), \(invite.line), \(invite.foods))
            """,
            logger: logger
        )
    }

    func invite(under code: InviteCode, logger: Logger) async throws -> Invite? {
        let rows = try await query(
            """
            SELECT name, line, foods,
              EXISTS (SELECT FROM users WHERE invite_id = invites.id AND google_id IS NOT NULL)
            FROM invites WHERE code_hash = \(code.hash)
            """,
            logger: logger
        )
        for try await (name, line, foods, isTaken) in rows.decode((String, String?, [String], Bool).self) {
            return Invite(name: name, line: line, foods: foods, isTaken: isTaken)
        }
        return nil
    }
}
