import Crypto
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

/// What someone wrote to our bot.
struct ChatEntry: Sendable {
    var words: String
    var chat: Int64
    /// The same for the same message, so when Telegram sends it twice, it is saved once.
    var key: String
    /// The number of their message in the chat, which the bot answers once the entry is sorted. Nil when it has already.
    var message: Int64?
    /// They said so after we asked.
    var ateIt = false
}

/// What the bot has to say about an entry, and where.
struct AnswerInChat: Equatable, Sendable {
    var chat: Int64
    /// The number of their message. Nil when the bot has answered it.
    var message: Int64?
    /// The day it is for them now, such as "2026-12-24".
    var today: String
    /// The entry on the days it is about, and nothing else on them.
    var latest: LatestDays

    var entry: Entry? { latest.days.first?.entries.first }
}

/// What came of `/undo`.
enum Undone: Equatable, Sendable {
    /// This one is gone.
    case entry(words: String)
    /// Telegram sent the same message once more, because our answer got lost.
    case before
    /// They wrote nothing today, or have taken back all of it.
    case nothing
}

extension DatabaseDiary {
    static let secondsOfALink: Double = 10 * 60
    /// The server that sorted an entry has this long to say so in the chat. After that it must have stopped.
    static let secondsToAnswer: Double = 5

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
            func first(_ query: PostgresQuery) async throws -> PostgresRow? {
                try await connection.query(query, logger: logger).collect().first
            }
            if let code,
                let person = try await first(
                    """
                    UPDATE telegram_links SET chat = \(chat), code_hash = NULL, code_expires_at = NULL
                    WHERE code_hash = \(code.hash) AND code_expires_at > \(now)
                    AND NOT EXISTS (SELECT 1 FROM telegram_links WHERE chat = \(chat))
                    RETURNING user_id
                    """)?.decode(UUID.self)
            {
                // Today doesn't suggest it any more, not even after they disconnect.
                try await connection.query(
                    "UPDATE users SET telegram_line_closed_at = \(now) WHERE id = \(person)", logger: logger)
                return .connected
            }
            // Only now, because Telegram can send the same message twice at once. The second one waited above
            // until the first was done, and finds its chat connected.
            guard try await first("SELECT 1 FROM telegram_links WHERE chat = \(chat)") != nil else { return .toNone }
            // The code of the other diary stays, so its link works once they have sent /stop.
            guard let code,
                try await first(
                    "SELECT 1 FROM telegram_links WHERE code_hash = \(code.hash) AND code_expires_at > \(now)") != nil
            else { return .connected }
            return .toAnotherDiary
        }
    }

    func disconnect(_ chat: Int64) async throws -> Bool {
        try await !postgres.query("DELETE FROM telegram_links WHERE chat = \(chat) RETURNING 1", logger: logger)
            .collect().isEmpty
    }

    /// Whose diary this chat belongs to.
    func findPerson(in chat: Int64, on connection: PostgresConnection) async throws -> Person? {
        try await people(
            """
            SELECT users.id, invite_id, time_zone, expires_at, badges_stopped_at IS NOT NULL,
              adult_at IS NOT NULL AND ai_consent_at IS NOT NULL
            FROM telegram_links JOIN users ON users.id = user_id
            WHERE chat = \(chat)
            """,
            on: connection
        ).first
    }

    func isConnected(_ chat: Int64) async throws -> Bool {
        try await !postgres.query("SELECT 1 FROM telegram_links WHERE chat = \(chat)", logger: logger)
            .collect().isEmpty
    }

    func save(_ entry: ChatEntry, at now: Date) async throws -> UUID? {
        try await postgres.withTransaction(logger: logger) { connection -> UUID? in
            guard let person = try await findPerson(in: entry.chat, on: connection) else { return nil }
            // Nobody can tell the person or the chat from it.
            let id = SHA256.hash(data: Data("\(person.id) \(entry.key)".utf8)).withUnsafeBytes {
                UUID(uuid: $0.loadUnaligned(as: uuid_t.self))
            }
            // The second of two at the same moment waits here until the first is saved.
            let isNew = try await !connection.query(
                """
                INSERT INTO entries (
                  id, user_id, words, written_at, time_zone, day, next_try_at, ate_it, from_telegram, message_to_answer
                )
                VALUES (\(id), \(person.id), \(entry.words), \(now), \(person.timeZone.identifier),
                  \(day(of: now, in: person.timeZone))::date, \(now), \(entry.ateIt), true, \(entry.message))
                ON CONFLICT (id) DO NOTHING RETURNING 1
                """,
                logger: logger
            ).collect().isEmpty
            return isNew ? id : nil
        }
    }

    func takeAnswer(about entry: UUID, at now: Date) async throws -> AnswerInChat? {
        try await postgres.withTransaction(logger: logger) { connection -> AnswerInChat? in
            let row = try await connection.query(
                """
                WITH due AS (
                  SELECT id, user_id, state, message_to_answer AS message FROM entries
                  WHERE id = \(entry) AND state <> 'waiting' AND message_to_answer IS NOT NULL FOR UPDATE
                ), taken AS (
                  UPDATE entries SET message_to_answer = NULL FROM due WHERE entries.id = due.id
                )
                SELECT chat, message FROM due JOIN telegram_links USING (user_id)
                WHERE state = 'sorted' AND chat IS NOT NULL
                """,
                logger: logger
            ).collect().first
            guard let (chat, message) = try row?.decode((Int64, Int64).self),
                let person = try await findPerson(in: chat, on: connection)
            else { return nil }
            return AnswerInChat(
                chat: chat, message: message, today: day(of: now, in: person.timeZone),
                latest: try await days(of: person, only: entry, at: now, on: connection)
            )
        }
    }

    func entry(_ id: UUID, in chat: Int64, at now: Date) async throws -> AnswerInChat? {
        try await postgres.withTransaction(logger: logger) { connection -> AnswerInChat? in
            guard let person = try await findPerson(in: chat, on: connection) else { return nil }
            return AnswerInChat(
                chat: chat, today: day(of: now, in: person.timeZone),
                latest: try await days(of: person, only: id, at: now, on: connection)
            )
        }
    }

    func save(_ answer: Answer, in chat: Int64, at now: Date) async throws {
        try await postgres.withTransaction(logger: logger) { connection in
            guard let person = try await findPerson(in: chat, on: connection) else { return }
            // The second of two at the same moment waits here until the first is saved.
            try await connection.query(
                "SELECT 1 FROM entries WHERE id = \(answer.entry) AND user_id = \(person.id) FOR UPDATE", logger: logger)
            let isSaved = try await !connection.query(
                """
                SELECT 1 FROM answers WHERE user_id = \(person.id) AND entry_id = \(answer.entry)
                  AND question = \(answer.question) AND choice = \(answer.choice)
                """,
                logger: logger
            ).collect().isEmpty
            guard !isSaved else { return }
            _ = try await save(answer, of: person, at: now, on: connection)
        }
    }

    func today(in chat: Int64, at now: Date) async throws -> LatestDays? {
        try await postgres.withTransaction(logger: logger) { connection -> LatestDays? in
            guard let person = try await findPerson(in: chat, on: connection) else { return nil }
            return try await days(of: person, day: day(of: now, in: person.timeZone), at: now, on: connection)
        }
    }

    func undoLast(in chat: Int64, for message: Int64, at now: Date) async throws -> Undone? {
        try await postgres.withTransaction(logger: logger) { connection -> Undone? in
            guard let person = try await findPerson(in: chat, on: connection) else { return nil }
            // The numbers in a chat only go up. The second of two at the same moment waits here for the first.
            let isNew = try await !connection.query(
                """
                UPDATE telegram_links SET last_undo = \(message)
                WHERE user_id = \(person.id) AND coalesce(last_undo < \(message), true) RETURNING 1
                """,
                logger: logger
            ).collect().isEmpty
            guard isNew else { return .before }
            let row = try await connection.query(
                """
                SELECT id, coalesce(edited_words, words) FROM entries
                WHERE user_id = \(person.id) AND day >= \(day(of: now, in: person.timeZone))::date
                ORDER BY written_at DESC, id LIMIT 1
                """,
                logger: logger
            ).collect().first
            guard let (id, words) = try row?.decode((UUID, String).self),
                try await undo(id, of: person, on: connection)
            else { return .nothing }
            return .entry(words: words)
        }
    }

    /// This is for everyone at once and shows nobody anything, so it names no user.
    func entriesToAnswer(at now: Date) async throws -> [UUID] {
        try await postgres.query(
            """
            SELECT id FROM entries WHERE message_to_answer IS NOT NULL
              AND (state = 'given_up' OR state = 'sorted' AND sorted_at <= \(now.addingTimeInterval(-Self.secondsToAnswer)))
            ORDER BY written_at LIMIT 100
            """,
            logger: logger
        ).collect().map { try $0.decode(UUID.self) }
    }
}
