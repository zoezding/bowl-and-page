import Configuration
import Foundation
import Logging
import PostgresNIO

@testable import App

/// The settings of a server for the tests. The database is the one in `compose.yaml`, and on GitHub
/// the one that `ci.yml` names in the environment.
func testConfig(overrides: [AbsoluteConfigKey: ConfigValue] = [:]) -> ConfigReader {
    ConfigReader(providers: [
        InMemoryProvider(values: overrides),
        EnvironmentVariablesProvider(),
        // The same as in compose.yaml.
        InMemoryProvider(values: [
            "database.host": "127.0.0.1",
            "database.user": "bowl",
            "database.password": "local-only",
            "database.name": "bowl_and_page",
            "rules.path": ConfigValue(.string(compiledRules.path()), isSecret: false),
        ]),
    ])
}

/// The database for tests, read the same way the server reads its own.
func testDatabase(
    overrides: [AbsoluteConfigKey: ConfigValue] = [:]
) throws -> PostgresClient.Configuration {
    try databaseConfiguration(from: testConfig(overrides: overrides).scoped(to: "database"))
}

/// Connects like a server does, for as long as `work` takes.
func withClient<Result>(
    _ database: PostgresClient.Configuration,
    _ work: (PostgresClient) async throws -> Result
) async throws -> Result {
    let postgres = PostgresClient(configuration: database, backgroundLogger: Logger(label: "tests"))
    return try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { await postgres.run() }
        defer { group.cancelAll() }
        return try await work(postgres)
    }
}

/// Hands the test the name of a new, empty database, and removes it afterwards.
func withEmptyDatabase(_ test: (String) async throws -> Void) async throws {
    await places.take()
    defer { await places.giveBack() }
    let name = "test_" + UUID().uuidString.lowercased().filter { $0 != "-" }
    let logger = Logger(label: "tests")
    try await withClient(testDatabase()) { postgres in
        try await postgres.query("CREATE DATABASE \(unescaped: name)", logger: logger)
        defer {
            _ = try? await postgres.query("DROP DATABASE \(unescaped: name) WITH (FORCE)", logger: logger)
        }
        try await test(name)
    }
}

/// All tests start at the same moment, but PostgreSQL takes 100 connections. One test needs up to
/// nine: eight for its server, and one to make and remove its database.
private let places = Places(10)

private actor Places {
    private var free: Int
    private var waiting: [CheckedContinuation<Void, Never>] = []

    init(_ count: Int) {
        free = count
    }

    func take() async {
        if free > 0 {
            free -= 1
        } else {
            await withCheckedContinuation { waiting.append($0) }
        }
    }

    func giveBack() {
        if waiting.isEmpty {
            free += 1
        } else {
            waiting.removeFirst().resume()
        }
    }
}
