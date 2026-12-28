import EntryReader
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import ServiceLifecycle
import Synchronization
import Testing

@testable import App

/// What Zoe hears in Telegram, and that nobody else notices when she doesn't.
@Suite(.timeLimit(.minutes(1)))
struct MessagesToZoeTests {
    private let sentence = "zebra soup under a purple moon"

    // MARK: "Ming sat down."

    @Test
    func sheHearsOnceWhoSatDown() async throws {
        let telegram = StandInTelegram()
        try await telegram.run { bot in
            try await withSite(bot: bot) { client, config in
                let code = try await newCode(["Ming"], config: config)
                var ming = Browser(invite: code)
                #expect(try await ming.write(sentence, in: client).status == .forbidden)
                // Their answer gets lost, so the browser sends it again.
                let id = UUID()
                _ = try await ming.write(sentence, id: id, start: Start(), in: client)
                let reply = try await ming.write(sentence, id: id, start: Start(), in: client)
                #expect(reply.status == .ok)
                ming.session = reply.session
                #expect(try await ming.write("toast", in: client).status == .ok)
            }
        }
        // By now the site has stopped, and before that it sent what was waiting.
        #expect(telegram.messages == ["Ming sat down."])
    }

    /// Someone can sign in first and write later.
    @Test
    func whoeverSignsInFirstSitsDownLater() async throws {
        try await withDiary { diary, invite in
            let account = GoogleAccount(id: "1001")
            let signedIn = try await diary.signIn(account, in: nil, with: invite, at: .now)
            let browser = try newBrowser(signedIn)
            let first = Writing(words: "toast", browser: browser, tickedIn: .gmt)
            #expect(satDown(try await diary.save(first, at: .now)) == "Ming")
            let second = Writing(words: "soup", browser: browser)
            #expect(satDown(try await diary.save(second, at: .now)) == nil)
        }
    }

    private func newBrowser(_ signedIn: SignedIn) throws -> SessionToken {
        guard case .signedIn(let browser, _) = signedIn else { throw NotSignedIn() }
        return browser
    }

    private struct NotSignedIn: Error {}

    private func satDown(_ saved: Saved) -> String? {
        guard case .written(_, _, _, let name) = saved else { return "nobody" }
        return name
    }

    // MARK: Errors

    @Test
    func anErrorReachesHerOnceWithoutAWordOfTheEntry() async throws {
        let telegram = StandInTelegram()
        try await telegram.run { bot in
            // Over a real connection, because only then the log knows the number of a request.
            try await withSite(bot: bot, over: .live) { client, config in
                var ming = Browser(invite: try await newCode(["Ming"], config: config))
                ming.session = try await ming.write("toast", start: Start(), in: client).session
                // PostgreSQL's own error quotes the whole row.
                try await run("ALTER TABLE entries ADD CHECK (day IS NULL) NOT VALID", config: config)
                for _ in 1...3 {
                    #expect(try await ming.write(sentence, in: client).status == .internalServerError)
                }
                // An address outside of `openapi.yaml`.
                try await run("DROP TABLE sessions", config: config)
                #expect(try await ming.ask(.post, "/auth/logout", in: client).status == .internalServerError)
            }
        }
        let messages = telegram.messages
        #expect(messages.count == 3)
        #expect(messages.first == "Ming sat down.")
        #expect(
            messages.dropFirst().first?.hasPrefix(
                "Failed to answer\nerror: PostgresTransactionError\noperation: writeEntry\nrequest: "
            ) == true
        )
        #expect(
            messages.last?.hasPrefix("Failed to answer\naddress: /auth/logout\nerror: PSQLError\nrequest: ") == true
        )
        #expect(!messages.joined().contains("zebra"))
    }

    @Test
    func theSameErrorComesOnceAnHour() {
        let clock = TestClock()
        let messages = Mutex<[String]>([])
        var logger = Logger(label: "tests") { _ in
            ErrorsToZoe(tell: { text in messages.withLock { $0.append(text) } }, now: { clock.now })
        }
        logger.logLevel = .trace
        func fail(_ why: String, try number: Int = 3, in logger: Logger) {
            logger.error("Could not sort", metadata: ["why": "\(why)", "try": "\(number)"], source: "App")
        }

        fail("a", in: logger)
        // Every request has a logger of its own.
        var request = logger
        request[metadataKey: "hb.request.id"] = "7"
        fail("a", try: 4, in: request)
        fail("b", in: request)
        clock.move(by: 60 * 60 - 1)
        fail("a", in: logger)
        clock.move(by: 1)
        fail("a", in: logger)
        #expect(
            messages.withLock { $0 } == [
                "Could not sort\nwhy: a", "Could not sort\nwhy: b\nrequest: 7", "Could not sort\nwhy: a",
            ]
        )
    }

    /// A library can put anything into its errors.
    @Test
    func onlyOurOwnErrorsReachHer() {
        let messages = Mutex<[String]>([])
        var logger = Logger(label: "tests") { _ in
            ErrorsToZoe(tell: { text in messages.withLock { $0.append(text) } })
        }
        logger.logLevel = .trace
        logger.error("\(sentence)", source: "PostgresNIO")
        logger.warning("A small thing", source: "App")
        #expect(messages.withLock { $0 } == [])
        logger.error("A real one", source: "API")
        #expect(messages.withLock { $0 } == ["A real one"])
    }

    /// Every deploy stops the server.
    @Test
    func whatIsWaitingStillGoesOutWhenItStops() async throws {
        let telegram = StandInTelegram()
        let texts = ["One", "Two", "Three"]
        try await telegram.run { bot in
            try await send(texts, through: bot, andStop: Log().logger)
        }
        #expect(telegram.messages == texts)
    }

    private func send(_ texts: [String], through bot: TestBot, andStop logger: Logger) async throws {
        let zoe = MessagesToZoe(bot: bot, logger: logger)
        texts.forEach(zoe.send)
        let group = ServiceGroup(services: [zoe], logger: Logger(label: "tests"))
        // It remembers this, and stops as soon as it runs.
        await group.triggerGracefulShutdown()
        try await group.run()
    }

    // MARK: Without Telegram

    @Test(arguments: StandInTelegram.Trouble.allCases)
    func withoutTelegramEverythingElseGoesOn(trouble: StandInTelegram.Trouble) async throws {
        let telegram = StandInTelegram(trouble)
        try await telegram.run { bot in
            try await withSite(bot: bot) { client, config in
                var ming = Browser(invite: try await newCode(["Ming"], config: config))
                let start = ContinuousClock.now
                let reply = try await ming.write(sentence, start: Start(), in: client)
                #expect(ContinuousClock.now - start < bot.patience)
                #expect(reply.status == .ok)
                ming.session = reply.session
                #expect(try await ming.days(in: client)?.first?.entries.map(\.words) == [sentence])
            }

            // The log says why, but not the token, which is in the address.
            let log = Log()
            var hasty = bot
            hasty.patience = .milliseconds(100)
            try await send(["Ming sat down."], through: hasty, andStop: log.logger)
            #expect(log.text.contains("Could not write to Zoe"), "\(log.text)")
            #expect(log.text.contains(trouble == .refuses ? "refused(status: 403)" : "Error"), "\(log.text)")
            #expect(!log.text.contains(StandInTelegram.token) && !log.text.contains("Ming"))
        }
        #expect(telegram.messages == [])
    }

    @Test
    func withoutBothValuesThereIsNoBot() throws {
        #expect(testBot(from: testConfig(overrides: [:])) == nil)
        #expect(testBot(from: testConfig(overrides: ["test.bot.token": "12:made-up"])) == nil)
        #expect(testBot(from: testConfig(overrides: ["test.bot.chat": "34"])) == nil)
        let both = testConfig(overrides: ["test.bot.token": " 12:made-up\n", "test.bot.chat": "34 "])
        let bot = try #require(testBot(from: both))
        #expect(bot.token == "12:made-up")
        #expect(bot.chat == "34")
        #expect(bot.address == "https://api.telegram.org")
    }
}

/// Takes the place of Telegram, on this computer.
final class StandInTelegram: Sendable {
    enum Trouble: CaseIterable {
        case refuses, slow, gone
    }

    /// Where a bot wants to have what people write to it.
    struct Webhook: Decodable, Equatable {
        var url: String
        var secret_token: String
        var allowed_updates: [String]
    }

    static let token = "12:made-up"

    private let state: Mutex<Trouble?>
    private let received = Mutex<[String]>([])
    private let forFriends = Mutex<[String]>([])
    private let registered = Mutex<[Webhook]>([])

    init(_ trouble: Trouble? = nil) {
        state = Mutex(trouble)
    }

    private var trouble: Trouble? { state.withLock { $0 } }
    /// To Zoe.
    var messages: [String] { received.withLock { $0 } }
    /// To every other chat, with its number in front.
    var messagesToFriends: [String] { forFriends.withLock { $0 } }
    var webhooks: [Webhook] { registered.withLock { $0 } }

    func recover() { state.withLock { $0 = nil } }

    func run(_ test: @Sendable (TestBot) async throws -> Void) async throws {
        try await Application(router: router()).test(.live) { client in
            let port = trouble == .gone ? 1 : try #require(client.port)
            var bot = TestBot(token: Self.token, chat: "34", address: "http://localhost:\(port)")
            if trouble != nil { bot.patience = .seconds(2) }
            try await test(bot)
        }
    }

    private func router() -> Router<BasicRequestContext> {
        struct Message: Decodable {
            /// Zoe's is a text, because that is what a setting is.
            enum Chat: Decodable {
                case zoe(String)
                case friend(Int64)

                init(from decoder: any Decoder) throws {
                    let value = try decoder.singleValueContainer()
                    if let number = try? value.decode(Int64.self) {
                        self = .friend(number)
                    } else {
                        self = .zoe(try value.decode(String.self))
                    }
                }
            }
            var chat_id: Chat
            var text: String
        }
        let router = Router()
        router.post("/bot\(Self.token)/sendMessage") { request, context -> HTTPResponse.Status in
            let message = try await request.decode(as: Message.self, context: context)
            if case .friend(let chat) = message.chat_id {
                self.forFriends.withLock { $0.append("\(chat): \(message.text)") }
                return .ok
            }
            guard case .zoe("34") = message.chat_id else { return .badRequest }
            switch self.trouble {
            case .refuses: return .forbidden
            case .slow: try await Task.sleep(for: .seconds(2.1))
            case .gone, nil: break
            }
            if self.trouble == nil { self.received.withLock { $0.append(message.text) } }
            return .ok
        }
        router.post("/bot\(Self.token)/getMe") { _, _ -> Response in
            guard self.trouble == nil else { throw HTTPError(.unauthorized) }
            let answer = #"{"ok": true, "result": {"id": 12, "is_bot": true, "username": "bowl_test_bot"}}"#
            return Response(status: .ok, body: .init(byteBuffer: ByteBuffer(string: answer)))
        }
        router.post("/bot\(Self.token)/setWebhook") { request, context -> HTTPResponse.Status in
            let webhook = try await request.decode(as: Webhook.self, context: context)
            self.registered.withLock { $0.append(webhook) }
            return .ok
        }
        return router
    }
}
