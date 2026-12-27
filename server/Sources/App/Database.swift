import Configuration
import Logging
import NIOSSL
import PostgresNIO

func databaseConfiguration(from config: ConfigReader) throws -> PostgresClient.Configuration {
    let host = try config.requiredString(forKey: "host")
    var configuration = PostgresClient.Configuration(
        host: host,
        port: config.int(forKey: "port", default: 5432),
        username: try config.requiredString(forKey: "user"),
        password: try config.requiredString(forKey: "password", isSecret: true),
        database: try config.requiredString(forKey: "name"),
        tls: try encryption(to: host, certificate: config.string(forKey: "ca.cert"))
    )
    // The smallest database takes 22, and during a deploy two servers run side by side.
    configuration.options.maximumConnections = 8
    return configuration
}

/// At its most detailed, PostgresNIO writes down every row and every error in full, with what people
/// wrote. So it never gets more detailed than `debug`.
func databaseLogger(_ logger: Logger) -> Logger {
    var logger = logger
    logger.logLevel = max(logger.logLevel, .debug)
    return logger
}

/// With the certificate, everything is encrypted, and the server checks that it reached our database.
/// Without it, only a database on this computer will do, so the password never travels unprotected.
private func encryption(
    to host: String,
    certificate: String?
) throws -> PostgresClient.Configuration.TLS {
    guard let certificate else {
        // On GitHub, the database next to the tests is called "db".
        guard ["127.0.0.1", "localhost", "db"].contains(host) else {
            throw MissingCertificate()
        }
        return .disable
    }
    var tls = TLSConfiguration.makeClientConfiguration()
    tls.trustRoots = .certificates(try NIOSSLCertificate.fromPEMBytes(Array(certificate.utf8)))
    return .require(tls)
}

struct MissingCertificate: Error, CustomStringConvertible {
    let description = """
        DATABASE_HOST is not on this computer, so the connection has to be encrypted. \
        Set DATABASE_CA_CERT to the certificate of the database.
        """
}

struct DatabaseNotThere: Error, CustomStringConvertible {
    let description = """
        The server needs its database, and can't reach it. On your own computer, start it with \
        "docker compose up -d --wait db".
        """
}

/// For a command that Zoe runs. The connection ends with the work.
func withDatabase<Answer: Sendable>(
    from config: ConfigReader, _ work: (PostgresClient, Logger) async throws -> Answer
) async throws -> Answer {
    let logger = {
        var logger = Logger(label: "bowl-and-page")
        logger.logLevel = .warning
        return logger
    }()
    let postgres = PostgresClient(
        configuration: try databaseConfiguration(from: config.scoped(to: "database")),
        backgroundLogger: logger
    )
    return try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { await postgres.run() }
        defer { group.cancelAll() }
        guard await canReach(postgres, logger: logger) else {
            throw DatabaseNotThere()
        }
        try await setUpTables(in: postgres, logger: logger)
        return try await work(postgres, logger)
    }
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
