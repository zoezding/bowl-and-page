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

    // MARK: The live site's database is on another computer

    @Test
    func aDatabaseElsewhereNeedsItsCertificate() throws {
        #expect(throws: MissingCertificate.self) {
            try testDatabase(overrides: ["database.host": "db.example.com"])
        }
        #expect(throws: (any Error).self) {
            try testDatabase(overrides: ["database.host": "db.example.com", "database.ca.cert": ""])
        }
        _ = try testDatabase(
            overrides: ["database.host": "db.example.com", "database.ca.cert": certificate]
        )
    }

    /// The database for the tests doesn't speak TLS, so a server that insists on it can't reach it.
    /// That it reaches one that does is checked with the finished image, in `ci.yml`.
    @Test
    func withACertificateNothingTravelsUnprotected() async throws {
        #expect(try await isReachable(testDatabase()))
        #expect(try await !isReachable(testDatabase(overrides: ["database.ca.cert": certificate])))
    }

    @Test
    func leavesRoomForASecondServer() throws {
        // The smallest database at DigitalOcean takes 22 connections.
        #expect(try testDatabase().options.maximumConnections * 2 <= 22)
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

/// Made for these tests, and nobody has its key.
private let certificate: ConfigValue = """
    -----BEGIN CERTIFICATE-----
    MIIBjjCCATWgAwIBAgIUFRq+BkWFnbpQOSI5GMYYzs/mrdswCgYIKoZIzj0EAwIw
    HTEbMBkGA1UEAwwST25seSBmb3IgdGhlIHRlc3RzMB4XDTI2MTIyNzAyMDAxNloX
    DTM2MTIyNDAyMDAxNlowHTEbMBkGA1UEAwwST25seSBmb3IgdGhlIHRlc3RzMFkw
    EwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEjI1phPpX55CbJVyNuTfhPxlYCCRxDcvt
    QhyRMHvc/OpiAMk2p0Lq074YviLt9pz6lTjyfuibqBmGmfV94JcwDqNTMFEwHQYD
    VR0OBBYEFANxBy3bNwdWtV8jZQn3tZ1izPvBMB8GA1UdIwQYMBaAFANxBy3bNwdW
    tV8jZQn3tZ1izPvBMA8GA1UdEwEB/wQFMAMBAf8wCgYIKoZIzj0EAwIDRwAwRAIg
    CoUXMOW+XgtSx9hqIyYXQ0+xEJywFizLXqAL9exLrroCIDrPWLA9GrNjmhnKVE6u
    DTegbP24rgL3mgvl/unmPOi7
    -----END CERTIFICATE-----
    """
