import BadgeRules
import Configuration
import Foundation
import Hummingbird
import Logging
import PostgresNIO

typealias AppRequestContext = BasicRequestContext

/// Puts the server together: database, badge rules, routes, and how they start and stop.
func buildApplication(config: ConfigReader) async throws -> some ApplicationProtocol {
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

    // Run from the top folder of the repo, "build/policy", "content" and "web/dist" are where
    // they should be.
    let rules = try await BadgeRules(
        compiledRules: URL(filePath: config.string(forKey: "rules.path", default: "build/policy"))
    )
    let content = URL(filePath: config.string(forKey: "content.path", default: "content"))
    let book = try Book(folder: content)
    // Off on the live site, because it can't recognise signs of a hard time yet.
    let hasFirstBadge = config.bool(forKey: "first.badge", default: false)
    let handlers = Handlers(
        book: book,
        firstBadge: try hasFirstBadge ? FirstBadgeContent(folder: content, book: book) : nil,
        trialBadge: { try await rules.trialBadge(for: $0) },
        isDatabaseUp: {
            guard let postgres else {
                return true
            }
            return await canReach(postgres, logger: logger)
        }
    )
    let router = try buildRouter(
        handlers: handlers,
        pageFolder: config.string(forKey: "page.folder", default: "web/dist")
    )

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

/// The addresses of `openapi.yaml`, and the page.
/// `pageFolder` holds the built page. Until `npm run build` there is none, and only Vite sends it.
func buildRouter(handlers: Handlers, pageFolder: String = "web/dist") throws -> Router<AppRequestContext> {
    let router = Router(context: AppRequestContext.self)
    router.addMiddleware {
        LogRequestsMiddleware(.info)
        PageHeaders()
        // Answers with a file when no route does.
        FileMiddleware(pageFolder, searchForIndexHtml: true)
    }
    try handlers.addRoutes(to: router.group().add(middleware: BodyLimit()))
    addPages(to: router, pageFolder: pageFolder)
    return router
}
