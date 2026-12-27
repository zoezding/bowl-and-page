import Crypto
import Foundation
import Logging
import ServiceLifecycle
import Synchronization

/// Our bot for friends. When the server starts, it tells Telegram where to send what people write, and
/// asks for the name of the bot. Until both have worked, nothing on the site mentions it.
final class FriendsBot: Service {
    private let bot: TelegramBot
    private let webhook: String
    private let retry: Duration
    private let logger: Logger
    private let found = Mutex<String?>(nil)

    init(_ bot: TelegramBot, siteAddress: String, retry: Duration = .seconds(60), logger: Logger) {
        self.bot = bot
        self.webhook = siteAddress + "/telegram/webhook"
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
            try await bot.ask("setWebhook", Webhook(url: webhook, secret_token: secret))
            found.withLock { $0 = name }
        } catch {
            logger.error("Could not set up the bot for friends", metadata: ["why": "\(TelegramProblem.reason(for: error))"])
        }
    }
}
