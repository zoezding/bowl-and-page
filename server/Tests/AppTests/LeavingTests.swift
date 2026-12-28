import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// Taking everything along, and deleting everything.
@Suite
struct LeavingTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")

    /// Tables that know nobody.
    private static let aboutNobody: Set = ["usage", "_hb_pg_migrations"]

    /// Where the file has each table. A new one that is about people needs a line here, a place in
    /// `DatabaseDiary.everything`, and a row in `fill`.
    private static let inTheFile = [
        "users": "account", "invites": "invite", "entries": "entries", "meals": "meals", "meal_foods": "foods",
        "feelings": "feelings", "claims": "claims", "health_notes": "health_notes", "user_badges": "badges",
        "answers": "answers", "page_stamps": "challenges", "user_sections": "margins", "telegram_links": "telegram",
        "bot_prompts": "asked_about", "weekly_summaries": "weeks",
    ]

    /// Columns that say nothing about them, so the file leaves them out.
    private static let leftOut: [String: Set<String>] = [
        "users": ["id", "invite_id", "monday_email_key"], "invites": ["id", "code_hash"],
        "entries": ["user_id", "tries", "next_try_at", "give_up_at", "message_to_answer"],
        "meals": ["entry_id", "position"], "meal_foods": ["meal_id", "position"],
        "feelings": ["entry_id", "position"], "claims": ["entry_id", "position"], "health_notes": ["entry_id"],
        "user_badges": ["user_id"], "answers": ["id", "user_id"],
        "page_stamps": ["user_id"], "user_sections": ["user_id"], "telegram_links": ["user_id", "code_hash"],
        "bot_prompts": ["user_id", "message"],
        "weekly_summaries": ["user_id", "asked_at", "thrown_away"],
    ]

    @Test
    func afterDeletingNoTableKnowsThem() async throws {
        try await withGoogle { client, config, google in
            let a = try await member(ming, "Ming", google, client, config)
            let b = try await member(lin, "Lin", google, client, config)
            let tables = try await tables(config)
            for table in tables.keys {
                #expect(try await count(table, config: config) == 2, "`fill` needs a row for \(table)")
            }
            let diaryOfB = try await b.days(in: client)

            let reply = try await a.ask(.delete, "/api/account", in: client)
            #expect(reply.status == .noContent)
            // Every table has only the row of B.
            for table in tables.keys {
                #expect(try await count(table, config: config) == 1, "\(table)")
            }
            #expect(try await b.days(in: client) == diaryOfB)

            // This browser is like any other now, and their link leads nowhere.
            var after = a
            for cookie in reply.cookies { after.keep(cookie) }
            #expect(after.invite == nil && after.session == nil)
            #expect(try await a.session(in: client) == Session(who: "stranger", canSignIn: true))
            #expect(try await a.ask(.delete, "/api/account", in: client).status == .notFound)
        }
    }

    @Test
    func theFileHasEveryColumnOfEveryTable() async throws {
        try await withGoogle { client, config, google in
            let a = try await member(ming, "Ming", google, client, config)
            _ = try await member(lin, "Lin", google, client, config)
            let reply = try await a.ask(.get, "/api/export", in: client)
            #expect(reply.status == .ok)
            let file = try JSONSerialization.jsonObject(with: Data(reply.text.utf8))

            // The hash of a sign-in stays here.
            let tables = try await tables(config).filter { $0.key != "sessions" }
            #expect(Set(tables.keys) == Set(Self.inTheFile.keys))
            for (table, columns) in tables {
                let record = try #require(Self.inTheFile[table].flatMap { find($0, in: file) }, "\(table)")
                #expect(columns.subtracting(record.keys) == Self.leftOut[table] ?? [], "\(table)")
            }
            let theirs = [
                "Soup", "dish", "food", "feeling", "claim", "note", "badge", "answer", "challenge", "margin", "week",
            ].map { "\($0) of Ming" }
            for words in theirs + ["ming@example.com"] {
                #expect(reply.text.contains(words), "\(words)")
            }
            // Every row of the other one has their name in it.
            #expect(!reply.text.contains("Lin") && !reply.text.contains("lin@"))
        }
    }

    @Test
    func theyAreOnlyForWhoeverIsSignedIn() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            func answers() async throws -> [HTTPResponse.Status] {
                try await [
                    browser.ask(.get, "/api/settings", in: client).status,
                    browser.ask(.patch, "/api/settings", body: "{}", in: client).status,
                    browser.ask(.patch, "/api/badges/fish", body: #"{"leftOut": true}"#, in: client).status,
                    browser.ask(.delete, "/api/telegram", in: client).status,
                    browser.ask(.get, "/api/export", in: client).status,
                    browser.ask(.delete, "/api/account", in: client).status,
                ]
            }
            #expect(try await answers() == Array(repeating: .notFound, count: 6))
            #expect(try await count("entries", config: config) == 1)
            #expect(try await count("invites", config: config) == 1)

            _ = try await browser.signIn(as: ming, at: google, in: client)
            _ = try await browser.write("Tea", in: client)
            #expect(try await answers() == [.ok, .ok, .noContent, .noContent, .ok, .noContent])
        }
    }

    /// The other browser has a diary of its own until its seven days are over.
    @Test
    func aTrialOnTheSameLinkStays() async throws {
        try await withGoogle { client, config, google in
            let code = try await newCode(["Ming"], config: config)
            var phone = Browser(invite: code)
            phone.session = try await phone.write("Toast", start: Start(), in: client).session
            var computer = Browser(invite: code)
            _ = try await computer.signIn(as: ming, at: google, in: client)
            #expect(try await computer.ask(.delete, "/api/account", in: client).status == .noContent)
            #expect(try await phone.days(in: client)?.first?.entries.map(\.words) == ["Toast"])
            #expect(try await phone.session(in: client).left == 0)
            #expect(try await count("invites", config: config) == 0)
        }
    }

    // MARK: Helpers

    /// Someone who is signed in, with one row in every table that is about people.
    private func member(
        _ account: GoogleAccount, _ name: String, _ google: StandInGoogle, _ client: any TestClientProtocol,
        _ config: ConfigReader
    ) async throws -> Browser {
        var browser = Browser(invite: try await newCode([name], config: config))
        let entry = UUID()
        browser.session = try await browser.write("Soup of \(name)", id: entry, start: Start(), in: client).session
        _ = try await browser.signIn(as: account, at: google, in: client)
        try await fill(entry, of: name, config: config)
        return browser
    }

    private func fill(_ entry: UUID, of name: String, config: ConfigReader) async throws {
        let meal = UUID()
        let rows: [PostgresQuery] = [
            "INSERT INTO meals VALUES (\(meal), \(entry), 1, \("dish of \(name)"), false, now(), 'GMT', now())",
            "INSERT INTO meal_foods VALUES (\(meal), 1, 'beef', \("food of \(name)"), 0)",
            "INSERT INTO feelings VALUES (\(entry), 1, \(meal), 'full', \("feeling of \(name)"), now(), 'GMT', now())",
            "INSERT INTO claims VALUES (\(entry), 1, NULL, \("claim of \(name)"), false, false)",
            "INSERT INTO health_notes VALUES (\(entry), \("note of \(name)"))",
            // Their first line brought one.
            "UPDATE user_badges SET badge = \("badge of \(name)") WHERE entry_id = \(entry)",
            "INSERT INTO user_sections SELECT user_id, 'iron', \("margin of \(name)"), now() FROM entries WHERE id = \(entry)",
            """
            INSERT INTO answers (user_id, entry_id, badge, choice, is_right, answered_at)
            SELECT user_id, id, 'iron', \("answer of \(name)"), true, now() FROM entries WHERE id = \(entry)
            """,
            """
            INSERT INTO page_stamps (user_id, chapter, questions)
            SELECT user_id, 0, ARRAY[\("challenge of \(name)")] FROM entries WHERE id = \(entry)
            """,
            """
            INSERT INTO weekly_summaries SELECT user_id, now(), \("week of \(name)"), now() FROM entries WHERE id = \(entry)
            """,
            // The number of a chat is another one for each of them.
            "INSERT INTO telegram_links (user_id, chat) SELECT user_id, \(name.count) FROM entries WHERE id = \(entry)",
            "INSERT INTO bot_prompts SELECT user_id, now(), 'lunch', now(), 5 FROM entries WHERE id = \(entry)",
        ]
        for row in rows { try await run(row, config: config) }
    }

    /// Every table that is about people, with its columns.
    private func tables(_ config: ConfigReader) async throws -> [String: Set<String>] {
        try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
            let rows = try await postgres.query(
                "SELECT table_name::text, column_name::text FROM information_schema.columns WHERE table_schema = 'public'",
                logger: Logger(label: "tests")
            ).collect().map { try $0.decode((String, String).self) }
            return Dictionary(grouping: rows, by: \.0)
                .filter { !Self.aboutNobody.contains($0.key) }
                .mapValues { Set($0.map(\.1)) }
        }
    }

    /// The first record under this name, however deep.
    private func find(_ name: String, in json: Any) -> [String: Any]? {
        if let list = json as? [Any] {
            return list.lazy.compactMap { find(name, in: $0) }.first
        }
        guard let record = json as? [String: Any] else { return nil }
        if let found = record[name] {
            return found as? [String: Any] ?? (found as? [[String: Any]])?.first
        }
        return record.values.lazy.compactMap { find(name, in: $0) }.first
    }
}
