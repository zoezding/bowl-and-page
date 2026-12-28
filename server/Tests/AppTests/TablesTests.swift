import Configuration
import Foundation
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// Like `DatabaseTests`, these need a real PostgreSQL. Each test makes a database of its own there.
@Suite
struct TablesTests {
    private let logger = Logger(label: "tables-tests")

    // MARK: When a server starts

    @Test
    func theServerMakesItsTablesBeforeItTakesRequests() async throws {
        try await withEmptyDatabase { name in
            let app = try await buildApplication(config: settings(database: name), reader: nil)
            try await app.test(.router) { client in
                try await client.execute(uri: "/health", method: .get) { #expect($0.status == .ok) }
                let made = try await withClient(database(name)) { try await tables(in: $0) }
                #expect(made == [
                    "answers", "bot_prompts", "claims", "entries", "feelings", "health_notes", "invites", "meal_foods",
                    "meals", "page_stamps", "sessions", "telegram_links", "usage", "user_badges", "user_sections", "users",
                    "weekly_summaries",
                ])
            }
        }
    }

    @Test
    func startingAgainChangesNothing() async throws {
        try await withTables { postgres in
            let before = try await everything(in: postgres)
            try await setUpTables(in: postgres, logger: logger)
            let after = try await everything(in: postgres)
            #expect(after == before)
        }
    }

    @Test
    func serversThatStartTogetherGetTheSameTables() async throws {
        let one = try await afterStarting(servers: 1)
        let many = try await afterStarting(servers: 5)
        #expect(one == many)
    }

    @Test
    func entriesFromBeforeTheQueueStayAndWaitInIt() async throws {
        let person = UUID()
        try await withEmptyDatabase { name in
            try await withClient(database(name)) { postgres in
                try await setUpTables(in: postgres, changes: [tableChanges[0]], logger: logger)
                try await postgres.query(newPerson(person, days: 7), logger: logger)
                for words in ["Two eggs", "Warm milk"] {
                    try await postgres.query(newEntry(of: person, words), logger: logger)
                }
                try await setUpTables(in: postgres, logger: logger)
                let entries = try await lines(
                    "SELECT concat_ws(', ', words, state, tries, next_try_at <= now()) FROM entries ORDER BY 1",
                    in: postgres
                )
                #expect(entries == ["Two eggs, waiting, 0, t", "Warm milk, waiting, 0, t"])
            }
        }
    }

    /// During a deploy, and after going back to an earlier version.
    @Test
    func anOlderServerLeavesNewerTablesAlone() async throws {
        let later = TableChange(name: "later", statements: ["CREATE TABLE later (id uuid PRIMARY KEY)"])
        try await withTables { postgres in
            try await setUpTables(in: postgres, changes: tableChanges + [later], logger: logger)
            let before = try await everything(in: postgres)
            #expect(before.contains("later id uuid NO"))

            try await setUpTables(in: postgres, logger: logger)
            let after = try await everything(in: postgres)
            #expect(after == before)
        }
    }

    /// Neither in the tables nor in the log, where the error ends up.
    @Test
    func aChangeThatFailsLeavesNothingBehind() async throws {
        let sentence = "zebra soup under a purple moon"
        let nobodysDay = "UPDATE entries SET day = NULL" as PostgresQuery
        let broken = TableChange(name: "broken", statements: ["CREATE TABLE half (id uuid)", nobodysDay])
        let person = UUID()
        try await withTables { postgres in
            try await postgres.query(newPerson(person, days: 7), logger: logger)
            try await postgres.query(newEntry(of: person, sentence), logger: logger)
            let before = try await everything(in: postgres)

            let ours = await #expect(throws: PostgresTransactionError.self) {
                try await setUpTables(in: postgres, changes: tableChanges + [broken], logger: logger)
            }
            let after = try await everything(in: postgres)
            #expect(after == before)
            #expect("\(try #require(ours))".contains("The change \"broken\" failed with PostgreSQL error 23502"))
            #expect(!"\(try #require(ours))".contains(sentence))

            // PostgreSQL's own error does quote the entry, so this test would notice.
            let theirs = await #expect(throws: PSQLError.self) {
                try await postgres.query(nobodysDay, logger: logger)
            }
            #expect(String(reflecting: try #require(theirs)).contains(sentence))

            // It let go of the lock, or this would wait forever.
            try await setUpTables(in: postgres, logger: logger)
        }
    }

    @Test
    func withoutADatabaseTheServerDoesNotStart() async throws {
        let app = try await buildApplication(config: settings(database: "nobody_made_this"), reader: nil)
        await #expect(throws: DatabaseNotThere.self) {
            try await app.test(.router) { _ in }
        }
        await #expect(throws: (any Error).self) {
            try await buildApplication(config: ConfigReader(provider: InMemoryProvider(values: [:])), reader: nil)
        }
    }

    // MARK: What the database refuses

    @Test
    func anInviteCodeAppearsOnce() async throws {
        try await withTables { postgres in
            try await postgres.query(newInvite(code: "a"), logger: logger)
            try await postgres.query(newInvite(code: "b"), logger: logger)
            await expectRefusal(of: newInvite(code: "a"), by: "invites_code_hash_key", in: postgres)
        }
    }

    @Test
    func anInviteBelongsToOneAccount() async throws {
        let invite = UUID()
        try await withTables { postgres in
            try await postgres.query(newInvite(invite, code: "a"), logger: logger)
            // Two browsers on trial, then the account, then one more trial.
            try await postgres.query(newPerson(invite: invite, days: 7), logger: logger)
            try await postgres.query(newPerson(invite: invite, days: 7), logger: logger)
            try await postgres.query(newPerson(invite: invite, google: "1"), logger: logger)
            try await postgres.query(newPerson(invite: invite, days: 7), logger: logger)
            await expectRefusal(
                of: newPerson(invite: invite, google: "2"), by: "one_account_per_invite", in: postgres
            )
        }
    }

    @Test
    func aGoogleAccountAppearsOnce() async throws {
        try await withTables { postgres in
            try await postgres.query(newPerson(google: "1"), logger: logger)
            try await postgres.query(newPerson(google: "2"), logger: logger)
            await expectRefusal(of: newPerson(google: "1"), by: "users_google_id_key", in: postgres)
        }
    }

    @Test
    func aPersonHasAGoogleAccountOrADateToExpire() async throws {
        try await withTables { postgres in
            for person in [newPerson(google: "1", days: 7), newPerson()] {
                await expectRefusal(of: person, by: "google_account_or_expires", in: postgres)
            }
        }
    }

    @Test
    func aTelegramChatBelongsToOnePerson() async throws {
        let ming = UUID()
        let lin = UUID()
        try await withTables { postgres in
            for (person, google) in [(ming, "1"), (lin, "2")] {
                try await postgres.query(newPerson(person, google: google), logger: logger)
            }
            try await postgres.query("INSERT INTO telegram_links (user_id, chat) VALUES (\(ming), 7)", logger: logger)
            await expectRefusal(
                of: "INSERT INTO telegram_links (user_id, chat) VALUES (\(lin), 7)", by: "telegram_links_chat_key",
                in: postgres)
            // It's a link that waits, or a chat.
            await expectRefusal(
                of: "INSERT INTO telegram_links (user_id) VALUES (\(lin))", by: "code_or_chat", in: postgres)
        }
    }

    @Test
    func anEntryHasAtMost500Characters() async throws {
        let person = UUID()
        try await withTables { postgres in
            try await postgres.query(newPerson(person, days: 7), logger: logger)
            let longest = String(repeating: "a", count: 500)
            try await postgres.query(newEntry(of: person, longest), logger: logger)
            await expectRefusal(of: newEntry(of: person, longest + "a"), by: "at_most_500_characters", in: postgres)
        }
    }

    @Test
    func anEntryAppearsOnce() async throws {
        let person = UUID()
        let entry = newEntry(of: person, "Two eggs")
        try await withTables { postgres in
            try await postgres.query(newPerson(person, days: 7), logger: logger)
            try await postgres.query(entry, logger: logger)
            await expectRefusal(of: entry, by: "entries_pkey", in: postgres)
        }
    }

    // MARK: What goes with what

    /// A new table without a row in `oneOfEach` fails this test, so nobody forgets it.
    @Test
    func deletingSomeoneEmptiesEveryTableOfThem() async throws {
        let ming = UUID()
        let lin = UUID()
        try await withTables { postgres in
            for row in oneOfEach(for: ming) + oneOfEach(for: lin) {
                try await postgres.query(row, logger: logger)
            }
            // An invite goes in a step of its own, and `usage` knows nobody.
            let personal = try await tables(in: postgres).filter { !["invites", "usage"].contains($0) }
            // In no order, because not every PostgreSQL sorts "users" and "user_sections" the same way.
            func rows() async throws -> Set<String> {
                let counts = personal.map { "SELECT '\($0) ' || count(*) FROM \($0)" }
                return Set(try await lines("\(unescaped: counts.joined(separator: " UNION ALL "))", in: postgres))
            }
            #expect(try await rows() == Set(personal.map { "\($0) 2" }))
            try await postgres.query("DELETE FROM users WHERE id = \(ming)", logger: logger)
            #expect(try await rows() == Set(personal.map { "\($0) 1" }))
            #expect(try await lines("SELECT id::text FROM users", in: postgres) == [lin.uuidString.lowercased()])
        }
    }

    @Test
    func undoingAnEntryTakesWhatWasFoundInItAndNothingElse() async throws {
        let person = UUID()
        let lunch = UUID()
        let later = UUID()
        try await withTables { postgres in
            for row in oneOfEach(for: person, entry: lunch) + [newEntry(later, of: person, "So full")] {
                try await postgres.query(row, logger: logger)
            }
            // It belongs to the meal of the entry before.
            try await postgres.query(
                """
                INSERT INTO feelings SELECT \(later), 1, id, 'full', 'So full', now(), time_zone, day FROM meals
                """,
                logger: logger
            )
            try await postgres.query("DELETE FROM entries WHERE id = \(lunch)", logger: logger)
            let left = try await lines(
                """
                SELECT 'meal' FROM meals UNION ALL SELECT 'food' FROM meal_foods
                UNION ALL SELECT 'claim' FROM claims UNION ALL SELECT 'note' FROM health_notes
                UNION ALL SELECT 'answer' FROM answers
                UNION ALL SELECT 'badge ' || badge || coalesce(' of ' || entry_id, '') FROM user_badges
                UNION ALL SELECT words || ', ' || coalesce(meal_id::text, 'no meal') FROM feelings
                """,
                in: postgres
            )
            // A badge that is coloured in stays.
            #expect(left == ["badge fats", "So full, no meal"])
        }
    }

    /// When an account goes, its invite goes too. A trial in another browser stays until its date.
    @Test
    func aTrialStaysWhenItsInviteGoes() async throws {
        let invite = UUID()
        try await withTables { postgres in
            try await postgres.query(newInvite(invite, code: "a"), logger: logger)
            try await postgres.query(newPerson(invite: invite, days: 7), logger: logger)
            try await postgres.query("DELETE FROM invites", logger: logger)
            let left = try await lines("SELECT coalesce(invite_id::text, 'no invite') FROM users", in: postgres)
            #expect(left == ["no invite"])
        }
    }

    // MARK: The day of an entry

    @Test
    func halfPastElevenAtNightInTorontoCountsForThatDay() async throws {
        // It is already the 25th in UTC, where the server runs.
        let moment = try Date("2026-12-25T04:30:00Z", strategy: .iso8601)
        let person = UUID()
        try await withTables { postgres in
            try await postgres.query(newPerson(person, days: 7), logger: logger)
            try await postgres.query(newEntry(of: person, "Warm milk", at: moment), logger: logger)
            let saved = try await lines(
                "SELECT day::text || ', ' || (written_at AT TIME ZONE time_zone)::text FROM entries", in: postgres
            )
            #expect(saved == ["2026-12-24, 2026-12-24 23:30:00"])
        }
    }

    @Test(arguments: [
        // Winter and summer time, and the far side of the date line.
        ("2026-12-25T04:59:59Z", "America/Toronto", "2026-12-24"),
        ("2026-12-25T05:00:00Z", "America/Toronto", "2026-12-25"),
        ("2026-07-02T03:59:59Z", "America/Toronto", "2026-07-01"),
        ("2026-07-02T04:00:00Z", "America/Toronto", "2026-07-02"),
        ("2026-12-31T11:00:00Z", "Pacific/Auckland", "2027-01-01"),
    ])
    func aDayChangesAtMidnightWhereTheyAre(moment: String, zone: String, expected: String) throws {
        let timeZone = try #require(TimeZone(identifier: zone))
        #expect(day(of: try Date(moment, strategy: .iso8601), in: timeZone) == expected)
    }

    /// British Columbia and Alberta stopped changing their clocks in 2026. On Linux, Swift brings time zone
    /// data of its own, and that can be older. The image and `ci.yml` give it newer data.
    @Test(arguments: [("America/Vancouver", "11:30"), ("America/Edmonton", "12:30")])
    func timeZonesAreUpToDate(zone: String, expected: String) throws {
        let moment = try Date("2026-12-24T18:30:00Z", strategy: .iso8601)
        let timeZone = try #require(TimeZone(identifier: zone))
        #expect(time(of: moment, in: timeZone) == expected, "Time zone data \(TimeZone.timeZoneDataVersion)")
    }

    // MARK: Helpers

    private func database(_ name: String) throws -> PostgresClient.Configuration {
        try testDatabase(overrides: ["database.name": ConfigValue(.string(name), isSecret: false)])
    }

    private func settings(database name: String) -> ConfigReader {
        testConfig(overrides: [
            "database.name": ConfigValue(.string(name), isSecret: false),
            "content.path": ConfigValue(.string(contentFolder.path()), isSecret: false),
        ])
    }

    private func withTables(_ test: (PostgresClient) async throws -> Void) async throws {
        try await withEmptyDatabase { name in
            try await withClient(database(name)) { postgres in
                try await setUpTables(in: postgres, logger: logger)
                try await test(postgres)
            }
        }
    }

    /// Starts them all at the same moment, and says what the database looks like then.
    private func afterStarting(servers: Int) async throws -> [String] {
        var result: [String] = []
        try await withEmptyDatabase { name in
            let database = try database(name)
            try await withThrowingTaskGroup(of: Void.self) { group in
                for _ in 1...servers {
                    group.addTask {
                        try await withClient(database) { try await setUpTables(in: $0, logger: logger) }
                    }
                }
                try await group.waitForAll()
            }
            result = try await withClient(database) { try await everything(in: $0) }
        }
        return result
    }

    private func newInvite(_ id: UUID = UUID(), code: String) -> PostgresQuery {
        "INSERT INTO invites (id, code_hash, name) VALUES (\(id), sha256(\(code)::text::bytea), 'Ming')"
    }

    private func newPerson(
        _ id: UUID = UUID(), invite: UUID? = nil, google: String? = nil, days: Int? = nil
    ) -> PostgresQuery {
        """
        INSERT INTO users (id, invite_id, google_id, time_zone, expires_at)
        VALUES (\(id), \(invite), \(google), 'America/Toronto', now() + \(days)::int8 * interval '1 day')
        """
    }

    private func newEntry(
        _ id: UUID = UUID(), of person: UUID, _ words: String, at moment: Date = .now
    ) -> PostgresQuery {
        let toronto = TimeZone(identifier: "America/Toronto")!
        return """
            INSERT INTO entries (id, user_id, words, written_at, time_zone, day)
            VALUES (\(id), \(person), \(words), \(moment), \(toronto.identifier), \(day(of: moment, in: toronto))::date)
            """
    }

    /// One row in every table that knows this person.
    private func oneOfEach(for person: UUID, entry: UUID = UUID()) -> [PostgresQuery] {
        let meal = UUID()
        return [
            newPerson(person, days: 7),
            "INSERT INTO sessions VALUES (sha256(\(person.uuidString)::text::bytea), \(person), now())",
            newEntry(entry, of: person, "Two eggs. I heard green tea is good. Full"),
            "INSERT INTO meals VALUES (\(meal), \(entry), 1, '', false, now(), 'America/Toronto', current_date)",
            "INSERT INTO meal_foods VALUES (\(meal), 1, 'egg', 'eggs', 4)",
            "INSERT INTO claims VALUES (\(entry), 1, 'green-tea', 'green tea is good', false, false)",
            "INSERT INTO feelings VALUES (\(entry), 1, \(meal), 'full', 'Full', now(), 'America/Toronto', current_date)",
            "INSERT INTO health_notes VALUES (\(entry), 'pregnancy')",
            "INSERT INTO user_badges VALUES (\(person), 'fats', current_date, \(entry))",
            "INSERT INTO user_sections VALUES (\(person), 'fats', 'Butter on my toast', now())",
            """
            INSERT INTO answers (user_id, entry_id, badge, choice, is_right, answered_at)
            VALUES (\(person), \(entry), 'fats', 'egg yolk', true, now())
            """,
            "INSERT INTO page_stamps VALUES (\(person), 0, '{challenge-0-1}', '{true}')",
            "INSERT INTO weekly_summaries VALUES (\(person), current_date, 'Eggs turned up on three days.', now())",
            "INSERT INTO telegram_links VALUES (\(person), sha256(\(person.uuidString)::text::bytea), now())",
            "INSERT INTO bot_prompts VALUES (\(person), current_date, 'lunch', now(), 5)",
        ]
    }

    private func expectRefusal(
        of query: PostgresQuery, by rule: String, in postgres: PostgresClient,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        let error = await #expect(throws: PSQLError.self, sourceLocation: sourceLocation) {
            try await postgres.query(query, logger: logger)
        }
        #expect(error?.serverInfo?[.constraintName] == rule, sourceLocation: sourceLocation)
    }

    private func tables(in postgres: PostgresClient) async throws -> [String] {
        try await lines(
            """
            SELECT tablename::text FROM pg_tables
            WHERE schemaname = 'public' AND tablename <> '_hb_pg_migrations' ORDER BY 1
            """,
            in: postgres
        )
    }

    /// Every column, rule and index, and the changes the database remembers.
    private func everything(in postgres: PostgresClient) async throws -> [String] {
        try await lines(
            """
            SELECT concat_ws(' ', table_name, column_name, data_type, is_nullable, column_default)
              FROM information_schema.columns WHERE table_schema = 'public'
            UNION ALL SELECT conrelid::regclass || ' ' || conname || ' ' || pg_get_constraintdef(oid)
              FROM pg_constraint WHERE connamespace = 'public'::regnamespace
            UNION ALL SELECT indexdef FROM pg_indexes WHERE schemaname = 'public'
            UNION ALL SELECT concat_ws(' ', "order", name) FROM _hb_pg_migrations
            ORDER BY 1
            """,
            in: postgres
        )
    }

    private func lines(_ query: PostgresQuery, in postgres: PostgresClient) async throws -> [String] {
        var lines: [String] = []
        for try await line in try await postgres.query(query, logger: logger).decode(String.self) {
            lines.append(line)
        }
        return lines
    }
}
