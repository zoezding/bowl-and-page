import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Synchronization
import Testing

@testable import App
@testable import EntryReader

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

    /// What our bot for friends says in a chat, or changes there.
    struct Said: Decodable, Equatable {
        struct Original: Decodable, Equatable {
            var message_id: Int64
        }
        struct Buttons: Decodable, Equatable {
            struct Button: Decodable, Equatable {
                var text: String
                var callback_data: String
            }
            var inline_keyboard: [[Button]]
        }
        /// Which of Telegram's methods it used.
        var method = ""
        var chat_id: Int64
        /// Of its own message, when it changes one.
        var message_id: Int64?
        var text: String
        /// The address of the one above the text.
        var picture: String?
        var reply_parameters: Original?
        var reply_markup: Buttons?

        var buttons: [String] { reply_markup?.inline_keyboard.flatMap { $0.map(\.text) } ?? [] }

        private enum CodingKeys: CodingKey {
            case chat_id, message_id, text, photo, caption, media, reply_parameters, reply_markup
        }

        init(from decoder: any Decoder) throws {
            struct Photo: Decodable { var type, media, caption: String }
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            chat_id = try fields.decode(Int64.self, forKey: .chat_id)
            message_id = try fields.decodeIfPresent(Int64.self, forKey: .message_id)
            reply_parameters = try fields.decodeIfPresent(Original.self, forKey: .reply_parameters)
            reply_markup = try fields.decodeIfPresent(Buttons.self, forKey: .reply_markup)
            if let photo = try fields.decodeIfPresent(Photo.self, forKey: .media) {
                #expect(photo.type == "photo")
                (picture, text) = (photo.media, photo.caption)
            } else {
                picture = try fields.decodeIfPresent(String.self, forKey: .photo)
                text = try fields.decode(String.self, forKey: fields.contains(.caption) ? .caption : .text)
            }
        }
    }

    static let token = "12:made-up"

    private let state: Mutex<Trouble?>
    private let errors = Mutex(0)
    private let received = Mutex<[String]>([])
    private let registered = Mutex<[Webhook]>([])
    private let inChats = Mutex<[Said]>([])
    private let fetchesPictures = Mutex(true)

    init(_ trouble: Trouble? = nil) {
        state = Mutex(trouble)
    }

    private var trouble: Trouble? { state.withLock { $0 } }
    /// To Zoe.
    var messages: [String] { received.withLock { $0 } }
    var webhooks: [Webhook] { registered.withLock { $0 } }
    /// To friends.
    var said: [Said] { inChats.withLock { $0 } }
    /// The number of what our bot said last. They go up, as in a real chat.
    var lastNumber: Int64 { Int64(5000 + said.count) }

    func recover() { state.withLock { $0 = nil } }
    /// As if our site didn't give them out.
    func cannotFetchPictures() { fetchesPictures.withLock { $0 = false } }
    /// The next few messages get an error.
    func fail(times: Int) { errors.withLock { $0 = times } }

    func run(_ test: @Sendable (TestBot) async throws -> Void) async throws {
        try await Application(router: router()).test(.live) { client in
            let port = trouble == .gone ? 1 : try #require(client.port)
            var bot = TestBot(token: Self.token, chat: "34", address: "http://localhost:\(port)")
            if trouble != nil { bot.patience = .seconds(2) }
            try await test(bot)
        }
    }

    private func router() -> Router<BasicRequestContext> {
        struct ToZoe: Decodable {
            var chat_id: String
            var text: String
        }
        let router = Router()
        for method in ["sendMessage", "editMessageText", "sendPhoto", "editMessageMedia", "editMessageCaption"] {
            router.post("/bot\(Self.token)/\(method)") { request, _ -> Response in
                let body = Data(buffer: try await request.body.collect(upTo: 1024 * 1024))
                switch self.trouble {
                case .refuses: return Response(status: .forbidden)
                case .slow: try await Task.sleep(for: .seconds(2.1))
                case .gone, nil: break
                }
                let isError = self.errors.withLock { left in
                    defer { left = max(0, left - 1) }
                    return left > 0
                }
                guard !isError else { return Response(status: .internalServerError) }
                guard self.trouble == nil else { return Response(status: .ok) }
                if let message = try? JSONDecoder().decode(ToZoe.self, from: body) {
                    #expect(message.chat_id == "34" && method == "sendMessage")
                    self.received.withLock { $0.append(message.text) }
                } else {
                    var said = try JSONDecoder().decode(Said.self, from: body)
                    said.method = method
                    #expect((said.message_id != nil) == method.hasPrefix("edit"))
                    #expect((said.picture != nil) == ["sendPhoto", "editMessageMedia"].contains(method))
                    // Telegram takes 1 to 4096 characters, but only 1024 under a picture, and 1 to 64 bytes for a button.
                    let most = ["sendMessage", "editMessageText"].contains(method) ? 4096 : 1024
                    #expect((1...most).contains(said.text.utf16.count))
                    for button in (said.reply_markup?.inline_keyboard ?? []).joined() {
                        #expect((1...64).contains(button.callback_data.utf8.count))
                    }
                    let hasPictures = self.fetchesPictures.withLock { $0 }
                    guard hasPictures || said.picture == nil else {
                        return self.refusal("failed to get HTTP URL content")
                    }
                    guard hasPictures || method != "editMessageCaption" else {
                        return self.refusal("there is no caption in the message to edit")
                    }
                    let isSame = self.inChats.withLock { all in
                        let before = all.last { $0.chat_id == said.chat_id && $0.message_id == said.message_id }
                        if said.message_id != nil, said == before { return true }
                        all.append(said)
                        return false
                    }
                    if isSame { return self.refusal("message is not modified: specified new message content and …") }
                }
                let answer = #"{"ok": true, "result": {"message_id": \#(self.lastNumber)}}"#
                return Response(status: .ok, body: .init(byteBuffer: ByteBuffer(string: answer)))
            }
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

    private func refusal(_ why: String) -> Response {
        let body = #"{"ok": false, "error_code": 400, "description": "Bad Request: \#(why)"}"#
        return Response(status: .badRequest, body: .init(byteBuffer: ByteBuffer(string: body)))
    }
}

/// Looks again and again whether something has happened by itself. The time limit of the suite ends it.
func wait(until isDone: () async throws -> Bool) async throws {
    while try await !isDone() { try await Task.sleep(for: .milliseconds(10)) }
}

/// The whole server with our bot for friends.
func withFriendsBot(
    reader: any EntryReader = StandIn(), _ test: @Sendable (SiteWithBot) async throws -> Void
) async throws {
    let telegram = StandInTelegram()
    try await telegram.run { zoe in
        let friends = TelegramBot(token: zoe.token, address: zoe.address)
        try await withGoogle(reader: reader, bot: zoe, friendsBot: friends) { client, config, google in
            try await wait { !telegram.webhooks.isEmpty }
            try await test(SiteWithBot(client: client, config: config, google: google, telegram: telegram))
        }
    }
}

/// The whole server, with a Google and a Telegram of our own.
struct SiteWithBot: Sendable {
    var client: any TestClientProtocol
    var config: ConfigReader
    var google: StandInGoogle
    var telegram: StandInTelegram
    /// Telegram gives every message a new number.
    private let numbers = Numbers()

    init(client: any TestClientProtocol, config: ConfigReader, google: StandInGoogle, telegram: StandInTelegram) {
        (self.client, self.config, self.google, self.telegram) = (client, config, google, telegram)
    }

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

    /// The same with a chat. The bot doesn't ask them any more whether they want questions at mealtimes.
    func member(_ account: GoogleAccount, _ name: String, in chat: Int64) async throws -> Browser {
        let browser = try await member(account, name)
        let code = try #require(try await code(for: browser))
        #expect(try await send("/start \(code)", in: chat)?.hasPrefix("Connected.") == true)
        try await run("UPDATE telegram_links SET questions_offered_at = now() WHERE chat = \(chat)", config: config)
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

    // MARK: In the chat

    /// Someone writes to the bot. This is what it says at once: nil while it's typing. Without a text, it is a photo.
    func send(_ text: String?, under caption: String? = nil, in chat: Int64) async throws -> String? {
        let reply = try await post(text, under: caption, in: chat, secret: secret)
        #expect(reply.status == .ok)
        return try atOnce(reply, in: chat)
    }

    /// Someone writes something that is for their diary. This is what the bot says about it.
    func write(_ text: String, in chat: Int64) async throws -> StandInTelegram.Said {
        let before = said(in: chat).count
        #expect(try await send(text, in: chat) == nil)
        try await wait { said(in: chat).count > before }
        return said(in: chat)[before]
    }

    func said(in chat: Int64) -> [StandInTelegram.Said] {
        telegram.said.filter { $0.chat_id == chat }
    }

    /// Someone presses a button under “Did you eat this?”, which was about these words. This is what shows for a moment.
    func press(
        _ button: String, in chat: Int64, under words: String?, message: Int64 = 900
    ) async throws -> String? {
        struct Answer: Decodable {
            var method: String
            var callback_query_id: String
            var text: String?
        }
        let original = words.map {
            """
            , "reply_to_message": {"message_id": \(message), "date": 1798113600, "text": "\($0)",
              "chat": {"id": \(chat), "type": "private"}}
            """
        }
        let reply = try await post(
            raw: """
                {"update_id": \(numbers.next()), "callback_query": {"id": "4711", "from": {"id": 7, "is_bot": false},
                "chat_instance": "1", "data": "\(button)", "message": {"message_id": \(message + 1), "date": 1798113601,
                "chat": {"id": \(chat), "type": "private"}, "text": "Not saved yet. Did you eat this?"\(original ?? "")}}}
                """, secret: secret)
        #expect(reply.status == .ok)
        let answer = try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8))
        #expect(answer.method == "answerCallbackQuery" && answer.callback_query_id == "4711")
        return answer.text
    }

    /// What Telegram sends us then. The same number twice is the same message once more.
    func post(
        _ text: String?, under caption: String? = nil, in chat: Int64, of type: String = "private",
        number: Int64? = nil, sentAt date: Date = .now, secret: String?
    ) async throws -> Reply {
        let content = text.map { #""text": "\#($0)""# }
            ?? #""photo": [{"file_id": "made-up"}]\#(caption.map { #", "caption": "\#($0)""# } ?? "")"#
        let number = number ?? numbers.next()
        return try await post(
            raw: """
                {"update_id": \(number), "message": {"message_id": \(number), "date": \(Int(date.timeIntervalSince1970)),
                "from": {"id": 7, "is_bot": false}, "chat": {"id": \(chat), "type": "\(type)", "first_name": "Ming"},
                \(content)}}
                """, secret: secret)
    }

    func post(raw body: String, secret: String?) async throws -> Reply {
        var headers: HTTPFields = [.contentType: "application/json"]
        headers[.init("X-Telegram-Bot-Api-Secret-Token")!] = secret
        return try await client.execute(
            uri: "/telegram/webhook", method: .post, headers: headers, body: ByteBuffer(string: body)
        ) { Reply(status: $0.status, text: String(buffer: $0.body), cookies: $0.headers[values: .setCookie]) }
    }

    /// What the answer to the webhook makes the bot say.
    private func atOnce(_ reply: Reply, in chat: Int64) throws -> String? {
        struct Answer: Decodable {
            var method: String
            var chat_id: Int64
            var action: String?
            var text: String?
        }
        let answer = try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8))
        #expect(answer.chat_id == chat)
        #expect(answer.method == (answer.text == nil ? "sendChatAction" : "sendMessage"))
        #expect(answer.action == (answer.text == nil ? "typing" : nil))
        return answer.text
    }

    private final class Numbers: Sendable {
        private let last = Mutex<Int64>(100)
        func next() -> Int64 { last.withLock { $0 += 1; return $0 } }
    }
}
