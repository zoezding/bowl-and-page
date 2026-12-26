import Configuration
import Foundation
import Hummingbird
import Logging
import PostgresNIO

typealias AppRequestContext = BasicRequestContext

/// Puts the server together: database, routes, and how they start and stop.
func buildApplication(config: ConfigReader) throws -> some ApplicationProtocol {
    let logger = {
        var logger = Logger(label: "bowl-and-page")
        logger.logLevel = config.string(forKey: "log.level", as: Logger.Level.self, default: .info)
        return logger
    }()

    let postgres = PostgresClient(
        configuration: try databaseConfiguration(from: config.scoped(to: "database")),
        backgroundLogger: logger
    )

    let router = buildRouter {
        await canReach(postgres, logger: logger)
    }

    // Run from the top folder of the repo, "content" is where it should be.
    let folder = URL(filePath: config.string(forKey: "content.path", default: "content"))
    addFirstBadgeRoutes(to: router, content: try FirstBadgeContent(folder: folder))

    var app = Application(
        router: router,
        configuration: ApplicationConfiguration(reader: config.scoped(to: "http")),
        logger: logger
    )
    app.addServices(postgres)
    return app
}

/// Takes the database check as a closure, so tests can run without a database.
func buildRouter(
    isDatabaseUp: @escaping @Sendable () async -> Bool
) -> Router<AppRequestContext> {
    let router = Router(context: AppRequestContext.self)
    router.addMiddleware {
        LogRequestsMiddleware(.info)
    }
    router.get("/health") { _, _ -> HTTPResponse.Status in
        await isDatabaseUp() ? .ok : .serviceUnavailable
    }
    return router
}
