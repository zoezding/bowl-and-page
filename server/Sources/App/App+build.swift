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

    let postgres = try databaseConfiguration(from: config.scoped(to: "database")).map {
        PostgresClient(configuration: $0, backgroundLogger: logger)
    }
    if postgres == nil {
        logger.notice("No DATABASE_HOST, so running without a database")
    }

    let router = buildRouter(pageFolder: config.string(forKey: "page.folder", default: "public")) {
        guard let postgres else {
            return true
        }
        return await canReach(postgres, logger: logger)
    }

    // Off on the live site, because it can't recognise signs of a hard time yet.
    if config.bool(forKey: "first.badge", default: false) {
        // Run from the top folder of the repo, "content" is where it should be.
        let folder = URL(filePath: config.string(forKey: "content.path", default: "content"))
        addFirstBadgeRoutes(to: router, content: try FirstBadgeContent(folder: folder))
    }

    var app = Application(
        router: router,
        configuration: ApplicationConfiguration(reader: config.scoped(to: "http")),
        logger: logger
    )
    if let postgres {
        app.addServices(postgres)
    }
    return app
}

/// Takes the database check as a closure, so tests can run without a database.
/// `pageFolder` holds the built page. In development there is none, and Vite sends the page.
func buildRouter(
    pageFolder: String = "public",
    isDatabaseUp: @escaping @Sendable () async -> Bool
) -> Router<AppRequestContext> {
    let router = Router(context: AppRequestContext.self)
    router.addMiddleware {
        LogRequestsMiddleware(.info)
        PageHeaders()
        // Answers with a file when no route does.
        FileMiddleware(pageFolder, searchForIndexHtml: true)
    }
    router.get("/health") { _, _ -> HTTPResponse.Status in
        await isDatabaseUp() ? .ok : .serviceUnavailable
    }
    return router
}
