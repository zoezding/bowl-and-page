import Configuration
import Logging
import PostgresNIO

/// Nil without a `DATABASE_HOST`. The live site has none yet, because it saves nothing.
func databaseConfiguration(from config: ConfigReader) throws -> PostgresClient.Configuration? {
    guard let host = config.string(forKey: "host") else {
        return nil
    }
    return PostgresClient.Configuration(
        host: host,
        port: config.int(forKey: "port", default: 5432),
        username: try config.requiredString(forKey: "user"),
        password: try config.requiredString(forKey: "password", isSecret: true),
        database: try config.requiredString(forKey: "name"),
        // Local only. The managed database refuses connections without TLS,
        // so task 0.7 adds TLS and its CA certificate here.
        tls: .disable
    )
}

/// Asks the database a trivial question, and gives up after two seconds.
func canReach(_ postgres: PostgresClient, logger: Logger) async -> Bool {
    await withTaskGroup(of: Bool.self) { group in
        group.addTask {
            do {
                try await postgres.query("SELECT 1", logger: logger)
                return true
            } catch {
                return false
            }
        }
        group.addTask {
            try? await Task.sleep(for: .seconds(2))
            return false
        }
        let firstAnswer = await group.next() ?? false
        group.cancelAll()
        return firstAnswer
    }
}
