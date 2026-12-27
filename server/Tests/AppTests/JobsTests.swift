import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import ServiceLifecycle
import Testing

@testable import App

/// What the server does by itself. Most of these need a real PostgreSQL.
@Suite
struct JobsTests {
    private let logger = Logger(label: "jobs-tests")

    @Test
    func aTrialThatEndedYesterdayIsGoneAndItsLinkWorksAgain() async throws {
        try await withSite { client, config in
            let database = try databaseConfiguration(from: config.scoped(to: "database"))
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            var lin = Browser(invite: try await newCode(["Lin"], config: config))
            ming.session = try await ming.write("Oatmeal", start: Start(), in: client).session
            lin.session = try await lin.write("Toast", start: Start(), in: client).session
            _ = try await withClient(database) { postgres in
                try await postgres.query(
                    """
                    UPDATE users SET expires_at = now() - interval '1 day'
                    WHERE id = (SELECT user_id FROM entries WHERE words = 'Oatmeal')
                    """,
                    logger: logger
                )
            }

            // The server cleans up when it starts.
            try await buildApplication(config: config, reader: StandIn()).test(.router) { [ming, lin] client in
                for table in ["users", "sessions", "entries"] {
                    let left = try await count(table, config: config)
                    #expect(left == 1, "\(table)")
                }
                let days = try await lin.days(in: client)
                #expect(days?.first?.entries.map(\.words) == ["Toast"])

                let session = try await ming.session(in: client)
                #expect(session == Session(who: "guest", seat: .init(name: "Ming"), left: 3))
                let again = try await ming.write("Ramen", start: Start(), in: client)
                #expect(again.written?.left == 2)
            }
        }
    }

    /// Browsers of someone with an account, which never runs out itself.
    @Test
    func aSignInThatRanOutGoesWithoutItsPerson() async throws {
        try await withEmptyDatabase { name in
            var configuration = try testDatabase()
            configuration.database = name
            try await withClient(configuration) { postgres in
                try await setUpTables(in: postgres, logger: logger)
                try await postgres.query(
                    "INSERT INTO users (google_id, time_zone) VALUES ('1', 'GMT')", logger: logger
                )
                for (code, end) in [("old", Date.now), ("new", Date.now.addingTimeInterval(60))] {
                    try await postgres.query(
                        """
                        INSERT INTO sessions (token_hash, user_id, expires_at)
                        SELECT convert_to(\(code), 'UTF8'), id, \(end) FROM users
                        """,
                        logger: logger
                    )
                }

                await deleteWhatRanOut(in: postgres, logger: logger)
                let left = try await postgres.query(
                    "SELECT convert_from(token_hash, 'UTF8') FROM sessions JOIN users ON users.id = user_id",
                    logger: logger
                ).collect().map { try $0.decode(String.self) }
                #expect(left == ["new"])
            }
        }
    }

    /// A chat that is connected has no code any more, so it stays.
    @Test
    func aTelegramLinkThatNobodyUsedGoes() async throws {
        try await withEmptyDatabase { name in
            var configuration = try testDatabase()
            configuration.database = name
            try await withClient(configuration) { postgres in
                try await setUpTables(in: postgres, logger: logger)
                try await postgres.query(
                    "INSERT INTO users (google_id, time_zone) VALUES ('old', 'GMT'), ('new', 'GMT'), ('used', 'GMT')",
                    logger: logger
                )
                try await postgres.query(
                    """
                    INSERT INTO telegram_links (user_id, code_hash, code_expires_at, chat)
                    SELECT id, CASE google_id WHEN 'used' THEN NULL ELSE convert_to(google_id, 'UTF8') END,
                      CASE google_id WHEN 'old' THEN now() WHEN 'new' THEN now() + interval '1 minute' END,
                      CASE google_id WHEN 'used' THEN 7 END
                    FROM users
                    """,
                    logger: logger
                )
                await deleteWhatRanOut(in: postgres, logger: logger)
                let without = try await postgres.query(
                    "SELECT google_id FROM users LEFT JOIN telegram_links ON user_id = id WHERE user_id IS NULL",
                    logger: logger
                ).collect().map { try $0.decode(String.self) }
                #expect(without == ["old"])
            }
        }
    }

    /// Without its tables the database refuses. The next round works again, and the log says how many
    /// went, but nothing about them.
    @Test
    func afterAFailureTheNextRoundWorks() async throws {
        try await withEmptyDatabase { name in
            var configuration = try testDatabase()
            configuration.database = name
            let log = Log()
            try await withClient(configuration) { postgres in
                await deleteWhatRanOut(in: postgres, logger: databaseLogger(log.logger))
                #expect(log.text.contains(#"Could not delete what ran out ["code": 42P01]"#))

                try await setUpTables(in: postgres, logger: logger)
                try await postgres.query(
                    "INSERT INTO users (time_zone, expires_at) VALUES ('Zebra/Land', now())", logger: logger
                )
                await deleteWhatRanOut(in: postgres, logger: databaseLogger(log.logger))
            }
            #expect(log.text.contains("Deleted what ran out"))
            #expect(log.text.contains(#""users": 1"#) && log.text.contains(#""sessions": 0"#))
            #expect(!log.text.contains("Zebra"))
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func aJobRunsAgainAndAgainUntilTheServerStops() async throws {
        let (rounds, round) = AsyncStream.makeStream(of: Void.self)
        let server = ServiceGroup(
            services: [Job(every: .milliseconds(1)) { round.yield() }], logger: logger
        )
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await server.run() }
            for await _ in rounds.prefix(3) {}
            await server.triggerGracefulShutdown()
            try await group.waitForAll()
        }
    }
}
