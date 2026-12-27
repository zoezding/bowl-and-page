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

    let quietLogger = databaseLogger(logger)
    let postgres = PostgresClient(
        configuration: try databaseConfiguration(from: config.scoped(to: "database")),
        backgroundLogger: quietLogger
    )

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
        isDatabaseUp: { await canReach(postgres, logger: quietLogger) },
        findInvite: { try await postgres.invite(under: $0, logger: quietLogger) },
        diary: DatabaseDiary(
            postgres: postgres,
            logger: quietLogger,
            entriesPerInvite: config.int(forKey: "trial.entries", default: 3)
        ),
        safety: try SafetyMessages(folder: content)
    )
    let router = try buildRouter(
        handlers: handlers,
        siteAddress: siteAddress(from: config),
        pageFolder: config.string(forKey: "page.folder", default: "web/dist")
    )

    var app = Application(
        router: router,
        configuration: ApplicationConfiguration(reader: config.scoped(to: "http")),
        logger: logger
    )
    app.addServices(
        postgres,
        Job(every: .seconds(60 * 60)) { await deleteWhatRanOut(in: postgres, logger: quietLogger) }
    )
    app.beforeServerStarts {
        // Without this check it would wait a whole minute before it says that something is wrong.
        guard await canReach(postgres, logger: quietLogger) else {
            throw DatabaseNotThere()
        }
        try await setUpTables(in: postgres, logger: quietLogger)
        await deleteWhatRanOut(in: postgres, logger: quietLogger)
    }
    return app
}

/// The addresses of `openapi.yaml`, the invite links, and the page.
/// `pageFolder` holds the built page. Until `npm run build` there is none, and only Vite sends it.
func buildRouter(
    handlers: Handlers,
    siteAddress: String = "http://localhost:8080",
    pageFolder: String = "web/dist"
) throws -> Router<AppRequestContext> {
    let router = Router(context: AppRequestContext.self)
    router.addMiddleware {
        RequestLog()
        PageHeaders()
        // Answers with a file when no route does.
        FileMiddleware(pageFolder, searchForIndexHtml: true)
    }
    let api = router.group()
        .add(middleware: OwnPagesOnly(siteAddress: siteAddress))
        .add(middleware: BodyLimit())
        .add(middleware: ReadCookies(siteAddress: siteAddress))
    try handlers.addRoutes(to: api)
    addInvites(to: router, find: handlers.findInvite, siteAddress: siteAddress, pageFolder: pageFolder)
    addPages(to: router, pageFolder: pageFolder)
    return router
}
