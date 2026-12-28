import Crypto
import Foundation
import Logging
import ServiceLifecycle
import Synchronization

/// Our bot for friends. When the server starts, it tells Telegram where to send what people write, and
/// asks for the name of the bot. Until both have worked, nothing on the site mentions it.
final class FriendsBot: Service {
    let siteAddress: String
    private let bot: TelegramBot
    private let retry: Duration
    private let logger: Logger
    private let found = Mutex<String?>(nil)

    init(_ bot: TelegramBot, siteAddress: String, retry: Duration = .seconds(60), logger: Logger) {
        self.bot = bot
        self.siteAddress = siteAddress
        self.retry = retry
        self.logger = logger
    }

    /// Such as `bowl_and_page_bot`. Nil until Telegram has said it.
    var name: String? { found.withLock { $0 } }

    /// Telegram sends it along with every message, so nobody else can write to our webhook. It is made from
    /// the token: so there is one value less to set, and two servers at once, during a deploy, have the same.
    private var secret: String {
        SHA256.hash(data: Data("webhook \(bot.token)".utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func isSecret(_ text: String?) -> Bool {
        // Two hashes take the same time to compare, however much of them is right.
        SHA256.hash(data: Data((text ?? "").utf8)) == SHA256.hash(data: Data(secret.utf8))
    }

    /// Writes to someone who hasn't just written to us.
    func send(_ text: String, to chat: Int64) async throws {
        try await bot.ask("sendMessage", BotMessage(chat_id: chat, text: text))
    }

    func run() async {
        // When the server stops, the waiting ends with an error, and there is nothing left to do.
        try? await cancelWhenGracefulShutdown {
            while true {
                if self.name == nil { await self.register() }
                try await Task.sleep(for: self.retry)
            }
        }
    }

    private func register() async {
        struct Answer: Decodable {
            struct Bot: Decodable { var username: String }
            var result: Bot
        }
        struct Webhook: Encodable {
            var url: String
            var secret_token: String
            var allowed_updates = ["message"]
        }
        do {
            let answer = try await bot.ask("getMe", [String: String]())
            let name = try JSONDecoder().decode(Answer.self, from: answer).result.username
            try await bot.ask("setWebhook", Webhook(url: siteAddress + "/telegram/webhook", secret_token: secret))
            found.withLock { $0 = name }
        } catch {
            logger.error("Could not set up the bot for friends", metadata: ["why": "\(TelegramProblem.reason(for: error))"])
        }
    }
}

/// The fields of https://core.telegram.org/bots/api#sendmessage that we use.
struct BotMessage: Encodable {
    var chat_id: Int64
    var text: String
    var link_preview_options = ["is_disabled": true]
}
