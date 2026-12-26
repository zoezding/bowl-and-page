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

    // Run from the top folder of the repo, "web/dist" and "content" are where they should be.
    let router = buildRouter(pageFolder: config.string(forKey: "page.folder", default: "web/dist")) {
        guard let postgres else {
            return true
        }
        return await canReach(postgres, logger: logger)
    }

    let content = URL(filePath: config.string(forKey: "content.path", default: "content"))
    let book = try Book(folder: content)

    // Off on the live site, because it can't recognise signs of a hard time yet.
    let hasFirstBadge = config.bool(forKey: "first.badge", default: false)
    // The first badge asks questions of chapters that aren't open yet.
    addBookRoutes(to: router, book: book, alsoAnswers: hasFirstBadge ? TrialBadge.all : [])
    if hasFirstBadge {
        addFirstBadgeRoutes(to: router, content: try FirstBadgeContent(folder: content, book: book))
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
/// `pageFolder` holds the built page. Until `npm run build` there is none, and only Vite sends it.
func buildRouter(
    pageFolder: String = "web/dist",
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
    addPages(to: router, pageFolder: pageFolder)
    return router
}
