import Configuration
import Logging
import PostgresNIO
import Testing

@testable import App

/// These need a real PostgreSQL. On your computer it is the one in `compose.yaml`, so start
/// that first. On GitHub, `ci.yml` starts one and names it in the environment.
/// Without a database they fail, so that nobody takes a skipped test for a passed one.
@Suite
struct DatabaseTests {
    @Test
    func reachesARealDatabase() async throws {
        #expect(try await isReachable(testDatabase()))
    }

    @Test
    func noticesWhenNobodyAnswers() async throws {
        // Nothing listens on port 1.
        #expect(try await !isReachable(testDatabase(overrides: ["database.port": 1])))
    }

    private func isReachable(_ database: PostgresClient.Configuration) async -> Bool {
        let logger = Logger(label: "database-tests")
        var configuration = database
        // A client only stops once its last attempt to connect has ended, and that takes ten
        // seconds unless we say otherwise.
        configuration.options.connectTimeout = .seconds(2)
        let postgres = PostgresClient(configuration: configuration, backgroundLogger: logger)
        return await withTaskGroup(of: Void.self) { group in
            group.addTask { await postgres.run() }
            let answer = await canReach(postgres, logger: logger)
            group.cancelAll()
            return answer
        }
    }
}

/// The database for tests, read the same way the server reads its own.
func testDatabase(
    overrides: [AbsoluteConfigKey: ConfigValue] = [:]
) throws -> PostgresClient.Configuration {
    let config = ConfigReader(providers: [
        InMemoryProvider(values: overrides),
        EnvironmentVariablesProvider(),
        // The same as in compose.yaml.
        InMemoryProvider(values: [
            "database.host": "127.0.0.1",
            "database.user": "bowl",
            "database.password": "local-only",
            "database.name": "bowl_and_page",
        ]),
    ])
    return try #require(try databaseConfiguration(from: config.scoped(to: "database")))
}
