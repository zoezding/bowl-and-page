import AsyncHTTPClient
import Foundation
import Logging
import ServiceLifecycle
import Synchronization

/// What Zoe hears from the site in Telegram: "Ming sat down.", and errors.
///
/// Nobody waits for it. When Telegram is out of reach, the message is lost, and everything else goes on.
struct MessagesToZoe: Service {
    private let bot: TestBot
    private let logger: Logger
    private let waiting: AsyncStream<String>
    private let queue: AsyncStream<String>.Continuation

    /// The logger must not lead back to Zoe.
    init(bot: TestBot, logger: Logger) {
        self.bot = bot
        self.logger = logger
        (waiting, queue) = AsyncStream.makeStream(bufferingPolicy: .bufferingOldest(20))
    }

    func send(_ text: String) {
        queue.yield(text)
    }

    func run() async {
        await withGracefulShutdownHandler {
            for await text in waiting {
                do {
                    try await bot.send(text)
                } catch {
                    // Only the kind of error: the address has the token in it.
                    let why = (error as? TelegramProblem).map { "\($0)" } ?? "\(type(of: error))"
                    logger.warning("Could not write to Zoe", metadata: ["why": "\(why)"])
                }
            }
        } onGracefulShutdown: {
            // What is waiting still goes out.
            queue.finish()
        }
    }
}

/// Zoe's own bot. It only sends, and only to her.
struct TestBot: Sendable {
    let token: String
    /// The number of her chat with it.
    let chat: String
    /// Tests have one of their own.
    var address = "https://api.telegram.org"
    var patience: Duration = .seconds(10)

    func send(_ text: String) async throws {
        var request = HTTPClientRequest(url: "\(address)/bot\(token)/sendMessage")
        request.method = .POST
        request.headers.add(name: "content-type", value: "application/json")
        request.body = .bytes(try JSONEncoder().encode(["chat_id": chat, "text": text]))
        let response = try await HTTPClient.shared.execute(request, timeout: .init(patience))
        guard response.status == .ok else {
            throw TelegramProblem.refused(status: Int(response.status.code))
        }
    }
}

enum TelegramProblem: Error {
    /// 401 and 404 are a wrong token. 400 is a wrong chat, and 403 one that Zoe hasn't started.
    case refused(status: Int)
}

/// Listens to the log, and tells Zoe about an error, at most once an hour about the same one.
struct ErrorsToZoe: LogHandler {
    private let tell: @Sendable (String) -> Void
    private let now: @Sendable () -> Date

    var metadata: Logger.Metadata = [:]
    var logLevel = Logger.Level.error
    /// Each logger has a copy of this struct, and all of them share this.
    private let told = Told()

    /// Tests have a clock of their own.
    init(tell: @escaping @Sendable (String) -> Void, now: @escaping @Sendable () -> Date = { .now }) {
        self.tell = tell
        self.now = now
    }

    subscript(metadataKey key: String) -> Logger.Metadata.Value? {
        get { metadata[key] }
        set { metadata[key] = newValue }
    }

    func log(event: LogEvent) {
        // A library can put anything into its errors, such as a whole row of the database.
        guard event.level >= .error, ["App", "API"].contains(event.source) else { return }
        // The number of the try is another one each time, like the one of the request.
        let details = (event.metadata ?? [:]).filter { $0.key != "try" }.map { "\($0.key): \($0.value)" }
        let error = (["\(event.message)"] + details.sorted()).joined(separator: "\n")
        guard told.isNews(error, at: now()) else { return }
        tell(error + (metadata["hb.request.id"].map { "\nrequest: \($0)" } ?? ""))
    }

    private final class Told: Sendable {
        private let times = Mutex<[String: Date]>([:])

        func isNews(_ error: String, at now: Date) -> Bool {
            times.withLock { times in
                times = times.filter { now.timeIntervalSince($0.value) < 60 * 60 }
                guard times[error] == nil else { return false }
                times[error] = now
                return true
            }
        }
    }
}
