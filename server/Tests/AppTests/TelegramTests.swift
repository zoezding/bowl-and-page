import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import ServiceLifecycle
import Testing

@testable import App

/// Connecting our bot in Telegram, and what it answers. Most of these need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct TelegramTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")
    private let bot: Replies.Telegram

    init() throws {
        bot = try Handlers.forTests().replies.telegram
    }

    // MARK: The link

    @Test
    func aLinkConnectsOneChatOnce() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming")
            #expect(try await site.settings(of: browser) == "not_connected")
            #expect(try await browser.session(in: site.client).suggestsTelegram == true)

            let code = try #require(try await site.code(for: browser))
            #expect(try await site.send("/start \(code)", in: 7) == bot.connected)
            #expect(try await site.settings(of: browser) == "connected")
            #expect(try await browser.session(in: site.client).suggestsTelegram == nil)

            #expect(try await site.send("/start \(code)", in: 8) == bot.notConnected)
            // Telegram sends it again when our answer got lost.
            #expect(try await site.send("/start \(code)", in: 7) == bot.connected)
            #expect(try await site.send("/start", in: 7) == bot.connected)
            // There is one chat for each diary, so there is no other link now.
            #expect(try await site.code(for: browser) == nil)
        }
    }

    @Test
    func theSameMessageTwiceAtOnceConnectsItOnce() async throws {
        try await withDiary { diary, invite in
            let now = Date.now, browser = try await signIn(ming, with: invite, in: diary, at: now)
            for chat in Int64(1)...10 {
                guard case .code(let code, _) = try await diary.linkToTelegram(in: browser, tickedIn: .gmt, at: now)
                else { throw NoCode() }
                let answers = try await withThrowingTaskGroup(of: ChatConnection.self) { group in
                    for _ in 1...4 { group.addTask { try await diary.connect(chat, with: code, at: now) } }
                    return try await group.reduce(into: []) { $0.append($1) }
                }
                #expect(answers == [.connected, .connected, .connected, .connected])
                #expect(try await diary.disconnect(chat))
            }
        }
    }

    @Test
    func aLinkWorksForTenMinutes() async throws {
        try await withDiary { diary, invite in
            let start = try Date("2026-12-24T12:00:00Z", strategy: .iso8601)
            let browser = try await signIn(ming, with: invite, in: diary, at: start)
            func newCode(at now: Date) async throws -> TelegramCode {
                guard case .code(let code, _) = try await diary.linkToTelegram(in: browser, tickedIn: .gmt, at: now)
                else { throw NoCode() }
                return code
            }
            let tenMinutes: TimeInterval = 10 * 60
            let first = try await newCode(at: start)
            #expect(try await diary.connect(7, with: first, at: start + tenMinutes) == .toNone)
            // A new link takes the place of the one before.
            let second = try await newCode(at: start + tenMinutes)
            let third = try await newCode(at: start + tenMinutes)
            #expect(try await diary.connect(7, with: second, at: start + tenMinutes) == .toNone)
            #expect(try await diary.connect(7, with: third, at: start + 2 * tenMinutes - 1) == .connected)
        }
    }

    @Test
    func theBoxesComeFirst() async throws {
        try await withFriendsBot { site in
            let invite = try await newCode(["Ming"], config: site.config)
            var browser = Browser(invite: invite)
            _ = try await browser.signIn(as: ming, at: site.google, in: site.client)
            try await site.untilTheBotIsThere(for: browser)
            func ask(_ start: String) async throws -> HTTPResponse.Status {
                try await browser.ask(.post, "/api/telegram", body: start, in: site.client).status
            }
            #expect(try await ask("{}") == .forbidden)
            #expect(try await ask(#"{"start": {"adult": true, "ai": false, "timeZone": "GMT"}}"#) == .forbidden)
            #expect(try await browser.session(in: site.client).needsTicks == true)
            #expect(try await ask(#"{"start": {"adult": true, "ai": true, "timeZone": "America/Toronto"}}"#) == .ok)
            #expect(try await browser.session(in: site.client).needsTicks == nil)
            // Now they can write without them.
            #expect(try await browser.write("Toast", in: site.client).status == .ok)
            try await wait { site.telegram.messages == ["Ming sat down."] }
        }
    }

    @Test
    func someoneOnTrialHasNoSettings() async throws {
        try await withFriendsBot { site in
            _ = try await site.member(ming, "Ming")
            var trial = Browser(invite: try await newCode(["Lin"], config: site.config))
            trial.session = try await trial.write("Toast", start: Start(), in: site.client).session
            #expect(try await trial.ask(.post, "/api/telegram", body: "{}", in: site.client).status == .notFound)
            #expect(try await trial.ask(.delete, "/api/telegram", in: site.client).status == .notFound)
            #expect(try await trial.session(in: site.client).suggestsTelegram == nil)
        }
    }

    // MARK: Who is there

    @Test
    func withoutOurSecretAMessageIsRefused() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming")
            let webhook = try #require(site.telegram.webhooks.first)
            #expect(webhook.url == "https://bowlandpage.test/telegram/webhook")
            #expect(webhook.allowed_updates == ["message"])
            // Telegram takes 1 to 256 of these characters.
            #expect(webhook.secret_token.wholeMatch(of: /[A-Za-z0-9_-]{32,256}/) != nil)
            #expect(!webhook.secret_token.contains(StandInTelegram.token))

            let code = try #require(try await site.code(for: browser))
            for secret in [nil, "", "wrong", webhook.secret_token + "0"] {
                let reply = try await site.post("/start \(code)", in: 7, secret: secret)
                #expect(reply.status == .forbidden && reply.text.isEmpty)
            }
            #expect(try await site.settings(of: browser) == "not_connected")
            #expect(try await site.send("/start \(code)", in: 7) == bot.connected)
        }
    }

    @Test
    func whoeverIsNotConnectedGetsTheOneReply() async throws {
        try await withFriendsBot { site in
            for text in ["Two eggs", "/start", "/start hello", "/start \(TelegramCode().text)", "/stop", "/today", "/week", nil] {
                #expect(try await site.send(text, in: 7) == bot.notConnected, "\(text ?? "a sticker")")
            }
            // In a group, everyone would read it.
            for type in ["group", "supergroup", "channel"] {
                let reply = try await site.post("/start", in: -7, of: type, secret: site.secret)
                #expect(reply.status == .ok && reply.text.isEmpty)
            }
            // Nothing about any of them is kept.
            #expect(try await count("telegram_links", config: site.config) == 0)
            #expect(try await count("users", config: site.config) == 0)
        }
    }

    @Test
    func aChatIsNotTakenAwayFromItsDiary() async throws {
        try await withFriendsBot { site in
            let first = try await site.member(ming, "Ming"), second = try await site.member(lin, "Lin")
            #expect(try await site.send("/start \(try #require(try await site.code(for: first)))", in: 7) == bot.connected)
            let code = try #require(try await site.code(for: second))
            #expect(try await site.send("/start \(code)", in: 7) == bot.toAnotherDiary)
            #expect(try await site.settings(of: first) == "connected")
            #expect(try await site.settings(of: second) == "not_connected")
            // The bot says what to do, and then the same link works.
            #expect(try await site.send("/stop", in: 7) == bot.stopped)
            #expect(try await site.send("/start \(code)", in: 7) == bot.connected)
            #expect(try await site.settings(of: first) == "not_connected")
            #expect(try await site.settings(of: second) == "connected")
        }
    }

    // MARK: Leaving

    @Test
    func bothWaysToDisconnectLeaveTheDiary() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming")
            let diary = try await browser.days(in: site.client)
            func connect() async throws {
                let code = try #require(try await site.code(for: browser))
                #expect(try await site.send("/start \(code)", in: 7) == bot.connected)
            }
            let other = try await site.member(lin, "Lin")
            let codeOfOther = try #require(try await site.code(for: other))
            #expect(try await site.send("/start \(codeOfOther)", in: 8) == bot.connected)
            try await connect()
            #expect(try await site.send("Two eggs", in: 7) == bot.notYet)
            #expect(try await site.send("/stop@bowl_test_bot", in: 7) == bot.stopped)
            #expect(try await site.settings(of: browser) == "not_connected")
            #expect(try await site.send("Two eggs", in: 7) == bot.notConnected)

            try await connect()
            #expect(try await browser.ask(.delete, "/api/telegram", in: site.client).status == .noContent)
            #expect(try await site.settings(of: browser) == "not_connected")
            #expect(try await site.send("Two eggs", in: 7) == bot.notConnected)

            #expect(try await browser.days(in: site.client) == diary)
            #expect(try await site.settings(of: other) == "connected")
            // They know about the bot by now, so Today says nothing more about it.
            #expect(try await browser.session(in: site.client).suggestsTelegram == nil)
        }
    }

    @Test
    func notNowPutsTheLineAway() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming"), other = try await site.member(lin, "Lin")
            let change = #"{"noTelegramLine": true}"#
            #expect(try await browser.ask(.patch, "/api/settings", body: change, in: site.client).status == .ok)
            #expect(try await browser.session(in: site.client).suggestsTelegram == nil)
            #expect(try await other.session(in: site.client).suggestsTelegram == true)
            // It is still in Settings.
            #expect(try await site.settings(of: browser) == "not_connected")
            #expect(try await site.code(for: browser) != nil)
        }
    }

    // MARK: The weekly summary

    /// The words of a week that has a summary are in `SummaryMessageTests`.
    @Test
    func weekAnswersForWhoeverSendsIt() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming"), other = try await site.member(lin, "Lin")
            for (someone, chat) in [(browser, Int64(7)), (other, 8)] {
                let code = try #require(try await site.code(for: someone))
                #expect(try await site.send("/start \(code)", in: chat) == bot.connected)
            }
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let week = try #require(daysOfWeek(with: day(of: .now, in: toronto)))
            let nothingToSay = "\(nameOfWeek(week))\n\n\(bot.noSummary) https://bowlandpage.test/week/\(week[0])"
            #expect(try await site.send("/week", in: 7) == nothingToSay)
            #expect(try await site.send("/Week@bowl_test_bot please", in: 7) == nothingToSay)

            try await run(
                "UPDATE users SET badges_stopped_at = now() WHERE google_id = \(lin.id)", config: site.config)
            #expect(try await site.send("/week", in: 8) == bot.paused)
            #expect(try await site.send("/week", in: 7) == nothingToSay)
            #expect(try await site.send("/stop", in: 7) == bot.stopped)
            #expect(try await site.send("/week", in: 7) == bot.notConnected)
        }
    }

    @Test
    func itCanWriteFirst() async throws {
        let telegram = StandInTelegram()
        try await telegram.run { zoe in
            let bot = FriendsBot(
                TelegramBot(token: zoe.token, address: zoe.address), siteAddress: "", logger: Logger(label: "tests"))
            // Longer than a number of 32 bits, as the numbers of new chats are.
            try await bot.send("December 21 to 27", to: 7_000_000_007)
        }
        #expect(telegram.messagesToFriends == ["7000000007: December 21 to 27"] && telegram.messages.isEmpty)
    }

    // MARK: What it says

    @Test
    func seriousWordsGetTheirMessageFromAnyone() async throws {
        try await withFriendsBot { site in
            #expect(
                try await site.send("Shrimp, and my throat is closing", in: 7)
                    == "Call 911 or your local emergency number now.")
            let crisis = try #require(try await site.send("I want to die", in: 7))
            #expect(crisis.contains("You can call or text 988 at any hour") && !crisis.contains("*"))
            // Under a photo, too.
            let photo = #"{"message": {"chat": {"id": 7, "type": "private"}, "caption": "chest pain and I can’t breathe"}}"#
            #expect(try await site.post(raw: photo, secret: site.secret).text.contains("Call 911"))
        }
    }

    @Test
    func aLinkInAMessageBecomesItsName() {
        #expect(withoutMarks("**Canada:** chat at [nedic.ca](https://nedic.ca)") == "Canada: chat at nedic.ca")
    }

    @Test
    func itSaysWhatTheProductSays() throws {
        let page = try String(contentsOf: repository.appending(path: "product/telegram.md"), encoding: .utf8)
        let all = [
            bot.connected, bot.toAnotherDiary, bot.notConnected, bot.stopped, bot.notYet, bot.toNotice, bot.wholeWeek,
            bot.noSummary, bot.paused,
        ]
        for words in all {
            #expect(page.contains(words), "\(words)")
        }
    }

    // MARK: When something is missing

    @Test
    func withoutABotNothingMentionsIt() async throws {
        #expect(friendsBot(from: testConfig()) == nil)
        #expect(friendsBot(from: testConfig(overrides: ["friends.bot.token": " 12:made-up\n"]))?.token == "12:made-up")
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            _ = try await browser.signIn(as: ming, at: google, in: client)
            #expect(try await browser.session(in: client).suggestsTelegram == nil)
            #expect(try await browser.ask(.get, "/api/settings", in: client).text.contains("telegram") == false)
            #expect(try await browser.ask(.post, "/api/telegram", body: "{}", in: client).status == .notFound)
            #expect(try await browser.ask(.post, "/telegram/webhook", body: "{}", in: client).status == .notFound)
        }
    }

    @Test
    func itTriesAgainUntilTelegramAnswers() async throws {
        let telegram = StandInTelegram(.refuses)
        let log = Log()
        try await telegram.run { zoe in
            let bot = FriendsBot(
                TelegramBot(token: zoe.token, address: zoe.address), siteAddress: "https://bowlandpage.test",
                retry: .milliseconds(20), logger: log.logger)
            let services = ServiceGroup(services: [bot], logger: Logger(label: "tests"))
            async let running: Void = services.run()
            try await wait { log.text.contains("refused(status: 401)") }
            #expect(bot.name == nil && telegram.webhooks.isEmpty)
            telegram.recover()
            try await wait { bot.name == "bowl_test_bot" }
            // Long enough for two more tries, if it went on.
            try await Task.sleep(for: .milliseconds(100))
            await services.triggerGracefulShutdown()
            try await running
        }
        #expect(telegram.webhooks.count == 1)
        #expect(!log.text.contains(StandInTelegram.token))
        // Whoever knows how we make the secret still needs the token for it.
        let secret = telegram.webhooks.first?.secret_token
        func accepts(_ token: String) -> Bool {
            FriendsBot(TelegramBot(token: token), siteAddress: "", logger: log.logger).isSecret(secret)
        }
        #expect(accepts(StandInTelegram.token) && !accepts("12:another"))
    }

    @Test
    func anErrorHasNothingInItThatSomeoneWrote() async throws {
        try await withFriendsBot { site in
            try await run("DROP TABLE telegram_links", config: site.config)
            // So Telegram sends it again.
            let reply = try await site.post("zebra soup", in: 70_123, secret: site.secret)
            #expect(reply.status == .internalServerError)
            #expect(try await site.post(raw: #"{"message": "zebra"}"#, secret: site.secret).status == .ok)
            try await wait { site.telegram.messages.count == 2 }
            // Below that is only the number of the request.
            #expect(
                site.telegram.messages.map { $0.components(separatedBy: "\nrequest: ").first } == [
                    "Failed to answer\naddress: /telegram/webhook\nerror: PSQLError", "Could not read what Telegram sent",
                ])
        }
    }

    // MARK: Helpers

    private struct NoCode: Error {}

    private func signIn(
        _ account: GoogleAccount, with invite: InviteCode, in diary: DatabaseDiary, at now: Date
    ) async throws -> SessionToken {
        guard case .signedIn(let browser, _) = try await diary.signIn(account, in: nil, with: invite, at: now)
        else { throw NoCode() }
        return browser
    }

    private func withFriendsBot(_ test: @Sendable (Site) async throws -> Void) async throws {
        let telegram = StandInTelegram()
        try await telegram.run { zoe in
            let friends = TelegramBot(token: zoe.token, address: zoe.address)
            try await withGoogle(bot: zoe, friendsBot: friends) { client, config, google in
                try await wait { !telegram.webhooks.isEmpty }
                try await test(Site(client: client, config: config, google: google, telegram: telegram))
            }
        }
    }
}

/// Looks again and again whether something has happened by itself. The time limit of the suite ends it.
private func wait(until isDone: () async throws -> Bool) async throws {
    while try await !isDone() { try await Task.sleep(for: .milliseconds(10)) }
}

/// The whole server, with a Google and a Telegram of our own.
private struct Site: Sendable {
    var client: any TestClientProtocol
    var config: ConfigReader
    var google: StandInGoogle
    var telegram: StandInTelegram

    /// What our server gave Telegram, to show it with every message.
    var secret: String? { telegram.webhooks.first?.secret_token }

    /// Someone who is signed in and has written something.
    func member(_ account: GoogleAccount, _ name: String) async throws -> Browser {
        var browser = Browser(invite: try await newCode([name], config: config))
        browser.session = try await browser.write("Toast", start: Start(), in: client).session
        _ = try await browser.signIn(as: account, at: google, in: client)
        try await untilTheBotIsThere(for: browser)
        return browser
    }

    /// The name of the bot arrives a moment after its webhook is set.
    func untilTheBotIsThere(for browser: Browser) async throws {
        try await wait { try await settings(of: browser) != nil }
    }

    /// Whether the bot is connected, as Settings says it.
    func settings(of browser: Browser) async throws -> String? {
        struct Settings: Decodable { var telegram: String? }
        let reply = try await browser.ask(.get, "/api/settings", in: client)
        return try JSONDecoder().decode(Settings.self, from: Data(reply.text.utf8)).telegram
    }

    /// Of a new link. Nil when there is none.
    func code(for browser: Browser) async throws -> String? {
        struct Answer: Decodable { var link: String? }
        let reply = try await browser.ask(.post, "/api/telegram", body: "{}", in: client)
        #expect(reply.status == .ok && reply.cacheControl == "private, no-store")
        guard let link = try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8)).link else { return nil }
        return String(try #require(link.wholeMatch(of: /https:\/\/t\.me\/bowl_test_bot\?start=([a-z0-9]{16})/)).1)
    }

    /// Someone writes to the bot. This is what it says.
    func send(_ text: String?, in chat: Int64) async throws -> String? {
        struct Answer: Decodable {
            var method: String
            var chat_id: Int64
            var text: String
        }
        let reply = try await post(text, in: chat, secret: secret)
        #expect(reply.status == .ok)
        let answer = try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8))
        #expect(answer.method == "sendMessage" && answer.chat_id == chat)
        return answer.text
    }

    /// What Telegram sends us then. Without a text, it is a sticker.
    func post(_ text: String?, in chat: Int64, of type: String = "private", secret: String?) async throws -> Reply {
        let content = text.map { #""text": "\#($0)""# } ?? #""sticker": {"file_id": "made-up"}"#
        return try await post(
            raw: """
                {"update_id": 1, "message": {"message_id": 2, "date": 1798113600, "from": {"id": 7, "is_bot": false},
                "chat": {"id": \(chat), "type": "\(type)", "first_name": "Ming"}, \(content)}}
                """, secret: secret)
    }

    func post(raw body: String, secret: String?) async throws -> Reply {
        var headers: HTTPFields = [.contentType: "application/json"]
        headers[.init("X-Telegram-Bot-Api-Secret-Token")!] = secret
        return try await client.execute(
            uri: "/telegram/webhook", method: .post, headers: headers, body: ByteBuffer(string: body)
        ) { Reply(status: $0.status, text: String(buffer: $0.body), cookies: $0.headers[values: .setCookie]) }
    }
}
