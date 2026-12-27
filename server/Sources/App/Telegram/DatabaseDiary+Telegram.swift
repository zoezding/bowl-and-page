import Foundation
import PostgresNIO

/// The one-time code in a link to our bot. It looks like the one of an invite, and here too the database only
/// has its hash.
typealias TelegramCode = InviteCode

enum LinkToTelegram: Equatable, Sendable {
    /// `satDown` is the name on their invite, when they ticked the two boxes for it.
    case code(TelegramCode, satDown: String?)
    /// They have to disconnect first.
    case connected
    case ticksMissing
}

enum ChatConnection: Equatable, Sendable {
    /// Since now, or since before.
    case connected
    /// They came with a good link of one diary, but their chat belongs to another one.
    case toAnotherDiary
    case toNone
}

extension DatabaseDiary {
    static let secondsOfALink: Double = 10 * 60

    func linkToTelegram(
        in browser: SessionToken, tickedIn timeZone: TimeZone?, at now: Date
    ) async throws -> LinkToTelegram? {
        try await postgres.withTransaction(logger: logger) { connection -> LinkToTelegram? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            var satDown: String?
            if !person.hasTicked {
                guard let timeZone else { return .ticksMissing }
                satDown = try await tick(for: person, in: timeZone, at: now, on: connection)
            }
            let code = TelegramCode()
            let isWaiting = try await !connection.query(
                """
                INSERT INTO telegram_links (user_id, code_hash, code_expires_at)
                VALUES (\(person.id), \(code.hash), \(now.addingTimeInterval(Self.secondsOfALink)))
                ON CONFLICT (user_id) DO UPDATE
                SET code_hash = excluded.code_hash, code_expires_at = excluded.code_expires_at
                WHERE telegram_links.chat IS NULL
                RETURNING 1
                """,
                logger: logger
            ).collect().isEmpty
            return isWaiting ? .code(code, satDown: satDown) : .connected
        }
    }

    func disconnectTelegram(in browser: SessionToken, at now: Date) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return false }
            try await connection.query("DELETE FROM telegram_links WHERE user_id = \(person.id)", logger: logger)
            return true
        }
    }

    func connect(_ chat: Int64, with code: TelegramCode?, at now: Date) async throws -> ChatConnection {
        try await postgres.withTransaction(logger: logger) { connection -> ChatConnection in
            func isThere(_ query: PostgresQuery) async throws -> Bool {
                try await !connection.query(query, logger: logger).collect().isEmpty
            }
            let isConnected = try await isThere("SELECT 1 FROM telegram_links WHERE chat = \(chat)")
            guard let code else { return isConnected ? .connected : .toNone }
            guard !isConnected else {
                // The code of the other diary stays, so its link works once they have sent /stop.
                let isGood = try await isThere(
                    "SELECT 1 FROM telegram_links WHERE code_hash = \(code.hash) AND code_expires_at > \(now)")
                return isGood ? .toAnotherDiary : .connected
            }
            let person = try await connection.query(
                """
                UPDATE telegram_links SET chat = \(chat), code_hash = NULL, code_expires_at = NULL
                WHERE code_hash = \(code.hash) AND code_expires_at > \(now) RETURNING user_id
                """,
                logger: logger
            ).collect().first?.decode(UUID.self)
            guard let person else { return .toNone }
            // Today doesn't suggest it any more, not even after they disconnect.
            try await connection.query(
                "UPDATE users SET telegram_line_closed_at = \(now) WHERE id = \(person)", logger: logger)
            return .connected
        }
    }

    func disconnect(_ chat: Int64) async throws -> Bool {
        try await !postgres.query("DELETE FROM telegram_links WHERE chat = \(chat) RETURNING 1", logger: logger)
            .collect().isEmpty
    }

    func isConnected(_ chat: Int64) async throws -> Bool {
        try await !postgres.query("SELECT 1 FROM telegram_links WHERE chat = \(chat)", logger: logger)
            .collect().isEmpty
    }
}
