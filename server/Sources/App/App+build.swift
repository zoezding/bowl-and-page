import BadgeRules
import Configuration
import EntryReader
import Foundation
import Hummingbird
import Logging
import PostgresNIO

typealias AppRequestContext = BasicRequestContext

/// Puts the server together: database, badge rules, routes, and how they start and stop.
/// Without a reader, entries are saved and wait for one. Without a writer, every week has our own sentences.
/// Without Google, nobody can sign in. Without the bot, Zoe hears nothing. Without the one for friends, nothing on
/// the site mentions it. The same goes for Resend and the email on Mondays.
func buildApplication(
    config: ConfigReader, reader: (any EntryReader)?, writer: (any SummaryWriter)? = nil, google: Google? = nil,
    bot: TestBot? = nil, friendsBot: TelegramBot? = nil, resend: Resend? = nil
) async throws -> some ApplicationProtocol {
    let (logger, zoe) = {
        var logger = Logger(label: "bowl-and-page")
        logger.logLevel = config.string(forKey: "log.level", as: Logger.Level.self, default: .info)
        let zoe = bot.map { MessagesToZoe(bot: $0, logger: logger) }
        if let zoe {
            logger.handler = MultiplexLogHandler([logger.handler, ErrorsToZoe(tell: zoe.send)])
        }
        return (logger, zoe)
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
    let questions = try QuestionPicker(folder: content, book: book)
    let hidden = HiddenBadges(book: book)
    let safety = try SafetyMessages(folder: content)
    let budget = ClaudeBudget(
        postgres: postgres, perMonth: config.int(forKey: "claude.dollars.per.month", default: 5), logger: quietLogger)
    let readings = DailyLimit(config.int(forKey: "readings.per.person", default: 30))
    let sorter = reader.map {
        EntrySorter(
            postgres: postgres, reader: $0, budget: budget, readings: readings, safety: safety,
            pickBadge: { try await rules.badge(for: $0) }, everyBadge: { try await rules.everyBadge(for: $0) },
            questions: questions, hidden: hidden, logger: quietLogger
        )
    }
    let isOpen = config.bool(forKey: "open.to.everyone", default: false)
    let diary = DatabaseDiary(
        postgres: postgres,
        logger: quietLogger,
        table: questions.table,
        hidden: hidden,
        trialEntries: config.int(forKey: "trial.entries", default: 3),
        isOpen: isOpen
    )
    let friendsBot = friendsBot.map { FriendsBot($0, siteAddress: siteAddress(from: config), logger: logger) }
    let newReaders = NewPeople(perAddress: config.int(forKey: "readers.per.address", default: 20))
    let newTrials = NewPeople(
        perAddress: config.int(forKey: "trials.per.address", default: 20),
        inAll: config.int(forKey: "trials.per.day", default: 200))
    let handlers = Handlers(
        book: book,
        questions: questions,
        challengeQuestions: try ChallengeQuestions(folder: content, book: book),
        isDatabaseUp: { await canReach(postgres, logger: quietLogger) },
        findInvite: { try await postgres.invite(under: $0, logger: quietLogger) },
        diary: diary,
        newReaders: newReaders,
        newTrials: newTrials,
        isOpen: isOpen,
        google: google,
        friendsBot: friendsBot,
        canEmail: resend != nil,
        safety: safety,
        replies: try Replies(folder: content, book: book),
        headlines: try Headlines(folder: content, book: book),
        pages: try ReadyMadePages(folder: content, book: book, isOpen: isOpen),
        sortEntry: { await sorter?.processEntry($0, mayDelete: $1) ?? .waits },
        tellZoe: { zoe?.send($0) }
    )
    let router = try buildRouter(
        handlers: handlers,
        siteAddress: siteAddress(from: config),
        pageFolder: config.string(forKey: "page.folder", default: "web/dist"),
        isListed: config.bool(forKey: "listed.in.search.engines", default: false)
    )

    var app = Application(
        router: router,
        configuration: ApplicationConfiguration(reader: config.scoped(to: "http")),
        logger: logger
    )
    if let zoe {
        // The first one stops last, so an error while the others stop still reaches her.
        app.addServices(zoe)
    } else {
        logger.warning("Without TEST_BOT_TOKEN and TEST_BOT_CHAT, Zoe doesn't hear about errors")
    }
    if let friendsBot {
        app.addServices(friendsBot)
    } else {
        logger.warning("Without FRIENDS_BOT_TOKEN, nobody can connect Telegram")
    }
    let everyHour: @Sendable () async -> Void = {
        await deleteWhatRanOut(in: postgres, logger: quietLogger)
        await lookAtTheCost(in: postgres, logger: quietLogger)
        newReaders.forgetYesterday()
        newTrials.forgetYesterday()
        readings.forgetYesterday()
    }
    app.addServices(postgres, Job(every: .seconds(60 * 60), work: everyHour))
    if let friendsBot {
        let botPrompts = BotPrompts(
            diary: diary, words: handlers.replies.telegram, send: { try await friendsBot.send($0, to: $1) })
        app.addServices(
            Job(every: .seconds(5 * 60)) { await botPrompts.askWhoIsDue() },
            Job(every: .seconds(5)) {
                do {
                    try await handlers.answerWhatIsDue()
                } catch where !Task.isCancelled {
                    logger.error("Could not look for answers in Telegram", metadata: ["why": "\(type(of: error))"])
                } catch {}
            })
    }
    if let sorter {
        app.addServices(Job(every: .seconds(5)) { await sorter.sortWhatIsDue() })
    } else {
        logger.warning("Without ANTHROPIC_API_KEY, entries are saved but not sorted")
    }
    let mondayMorning = MondayMorning(
        diary: diary,
        writer: writer.map {
            WeekWriter(
                diary: diary, writer: $0, budget: budget, questions: questions,
                sentences: WeekSentences(book: book, questions: questions))
        },
        messages: friendsBot.map { bot in
            SummaryMessages(
                diary: diary, text: { handlers.message(about: $0) },
                send: { try await bot.send(BotMessage(text: $0), to: $1) })
        },
        emails: resend.map { resend in
            MondayEmails(
                diary: diary, words: handlers.replies.email, siteAddress: siteAddress(from: config),
                isReady: { handlers.shown($0).counts != nil }, send: { try await resend.send($0, once: $1) })
        }
    )
    if resend == nil {
        logger.warning("Without RESEND_API_KEY, nobody can get an email on Mondays")
    }
    if mondayMorning.writer != nil || mondayMorning.messages != nil || mondayMorning.emails != nil {
        app.addServices(Job(every: .seconds(10 * 60)) { await mondayMorning.lookAtLastWeek() })
    }
    app.beforeServerStarts {
        // Without this check it would wait a whole minute before it says that something is wrong.
        guard await canReach(postgres, logger: quietLogger) else {
            throw DatabaseNotThere()
        }
        try await setUpTables(in: postgres, logger: quietLogger)
        await everyHour()
    }
    return app
}

/// Claude, or nil without a key.
func entryReader(from config: ConfigReader) throws -> (any EntryReader)? {
    guard let key = copied("anthropic.api.key", from: config) else { return nil }
    let content = config.string(forKey: "content.path", default: "content")
    return try ClaudeEntryReader(apiKey: key, content: URL(filePath: content))
}

/// Claude again, with the same key.
func summaryWriter(from config: ConfigReader) -> (any SummaryWriter)? {
    copied("anthropic.api.key", from: config).map { ClaudeSummaryWriter(apiKey: $0) }
}

/// Google, or nil without both of its values.
func google(from config: ConfigReader) -> Google? {
    guard let id = copied("google.client.id", from: config),
        let secret = copied("google.client.secret", from: config)
    else {
        return nil
    }
    return Google(
        clientID: id, clientSecret: secret, wayBack: siteAddress(from: config) + "/auth/google/callback"
    )
}

/// The bot that writes to Zoe, or nil without both of its values.
func testBot(from config: ConfigReader) -> TestBot? {
    guard let token = copied("test.bot.token", from: config),
        let chat = copied("test.bot.chat", from: config)
    else {
        return nil
    }
    return TestBot(token: token, chat: chat)
}

/// The bot that friends write to, or nil without its token.
func friendsBot(from config: ConfigReader) -> TelegramBot? {
    copied("friends.bot.token", from: config).map { TelegramBot(token: $0) }
}

/// The service that sends our emails, or nil without its key.
func resend(from config: ConfigReader) -> Resend? {
    copied("resend.api.key", from: config).map { Resend(key: $0) }
}

/// A value from another website, or nil without one. Copying it easily takes a space or a new line along.
private func copied(_ key: ConfigKey, from config: ConfigReader) -> String? {
    let value = config.string(forKey: key, isSecret: true, default: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return value.isEmpty ? nil : value
}

/// The addresses of `openapi.yaml`, signing in, the invite links, and the page.
/// `pageFolder` holds the built page. Until `npm run build` there is none, and only Vite sends it.
func buildRouter(
    handlers: Handlers,
    siteAddress: String = "http://localhost:8080",
    pageFolder: String = "web/dist",
    isListed: Bool = false
) throws -> Router<AppRequestContext> {
    // Some tools only ask whether a page is there, with HEAD.
    let router = Router(context: AppRequestContext.self, options: .autoGenerateHeadEndpoints)
    router.addMiddleware {
        RequestLog()
        PageHeaders(isListed: isListed)
        OneAddress(siteAddress: siteAddress)
        // Answers with a file when no route does.
        FileMiddleware(pageFolder)
    }
    let api = router.group()
        .add(middleware: OwnPagesOnly(siteAddress: siteAddress))
        .add(middleware: BodyLimit())
        .add(middleware: ReadCookies(siteAddress: siteAddress))
    try handlers.addRoutes(to: api)
    addSignIn(to: api, google: handlers.google, diary: handlers.diary, siteAddress: siteAddress)
    if let friendsBot = handlers.friendsBot {
        addTelegram(to: router.group().add(middleware: BodyLimit()), bot: friendsBot, handlers: handlers)
    }
    // It is always there. Whoever has an old email can stop the next ones, whatever happens to our key.
    addWayOutOfEmails(to: router.group().add(middleware: BodyLimit()), diary: handlers.diary)
    addInvites(
        to: router, find: handlers.findInvite, pages: handlers.pages, siteAddress: siteAddress, pageFolder: pageFolder)
    addPages(to: router, pages: handlers.pages, siteAddress: siteAddress, pageFolder: pageFolder)
    return router
}
