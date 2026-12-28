import Foundation
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// Our bot without the loops of the server, so a test says what happens when. One chat is connected: 7.
final class BotInChat: Sendable {
    let handlers: Handlers
    let diary: DatabaseDiary
    /// The same person on the website.
    let browser: SessionToken
    let telegram: StandInTelegram
    private let numbers = Mutex<Int64>(0)

    init(handlers: Handlers, diary: DatabaseDiary, browser: SessionToken, telegram: StandInTelegram) {
        (self.handlers, self.diary, self.browser, self.telegram) = (handlers, diary, browser, telegram)
    }

    var lastMessage: Int64 { numbers.withLock { $0 } }

    /// - Parameter ours: the number of a message of the bot, when this is a reply to it.
    func message(
        _ text: String?, under caption: String? = nil, at date: Date = .now, replyTo ours: Int64? = nil
    ) -> TelegramUpdate {
        let number = numbers.withLock { $0 += 1; return $0 }
        return TelegramUpdate(
            update_id: number,
            message: .init(
                message_id: number, date: Int64(date.timeIntervalSince1970), chat: .init(id: 7, type: "private"),
                text: text, caption: caption, reply_to_message: ours.map { .init(message_id: $0, date: 0) }))
    }

    /// Until it has said all it has to say.
    func hears(
        _ text: String?, under caption: String? = nil, at date: Date = .now, replyTo ours: Int64? = nil
    ) async throws {
        try await handlers.botAnswer(to: message(text, under: caption, at: date, replyTo: ours)).afterwards?()
    }

    /// What it says right away. Nil when it needs longer.
    func answer(to text: String?, under caption: String? = nil) async throws -> String? {
        let answer = try await handlers.botAnswer(to: message(text, under: caption))
        try await answer.afterwards?()
        return answer.call?.text
    }

    /// Someone presses the button with these words under something it said, which has this number in the chat.
    ///
    /// - Returns: what shows for a moment.
    @discardableResult
    func press(
        _ words: String, under said: StandInTelegram.Said, in chat: Int64 = 7, message: Int64 = 901,
        about original: TelegramUpdate.Original? = nil
    ) async throws -> String? {
        let button = try #require(said.reply_markup?.inline_keyboard.joined().first { $0.text == words })
        let isCaption = said.picture != nil || said.method == "editMessageCaption"
        let ours = TelegramUpdate.Message(
            message_id: message, date: 1_798_113_601, chat: .init(id: chat, type: "private"),
            text: isCaption ? nil : said.text, caption: isCaption ? said.text : nil, reply_to_message: original)
        let number = numbers.withLock { $0 += 1; return $0 }
        let press = TelegramUpdate.Press(id: "press \(number)", message: ours, data: button.callback_data)
        let answer = try await handlers.botAnswer(to: TelegramUpdate(update_id: number, callback_query: press))
        #expect(answer.call?.method == "answerCallbackQuery" && answer.call?.callback_query_id == press.id)
        try await answer.afterwards?()
        return answer.call?.text
    }

    /// What the loop of the server does.
    func sort(with reader: any EntryReader) async throws {
        let soon = Date.now + 60
        try await EntrySorter.forTests(diary.postgres, reader: reader, now: { soon }).sortWhatIsDue()
    }

    func states() async throws -> [String] {
        try await diary.postgres.query("SELECT state FROM entries ORDER BY written_at", logger: diary.logger)
            .collect().map { try $0.decode(String.self) }
    }

    /// How many entries the bot hasn't said anything about yet.
    func unanswered() async throws -> Int {
        try await diary.postgres.query(
            "SELECT id FROM entries WHERE message_to_answer IS NOT NULL", logger: diary.logger
        ).collect().count
    }

    func times() async throws -> [Date] {
        try await diary.postgres.query("SELECT written_at FROM entries ORDER BY written_at", logger: diary.logger)
            .collect().map { try $0.decode(Date.self) }
    }
}

/// - Parameters:
///   - pickBadge: without it, no entry brings a knowledge badge.
///   - offersQuestions: whether the bot still has to ask if they want questions at mealtimes.
func withBot(
    reader: any EntryReader = StandIn(), pickBadge: @escaping PickBadge = { _ in nil }, offersQuestions: Bool = false,
    patience: Duration = .seconds(10), telegram: StandInTelegram = StandInTelegram(),
    logger: Logger = Logger(label: "tests"), _ test: @Sendable (BotInChat) async throws -> Void
) async throws {
    try await telegram.run { zoe in
        try await withDiary { diary, invite in
            let ming = GoogleAccount(id: "1001", email: "ming@example.com")
            guard case .signedIn(let browser, _) = try await diary.signIn(ming, in: nil, with: invite, at: .now),
                case .code(let code, _) = try await diary.linkToTelegram(in: browser, tickedIn: .gmt, at: .now)
            else { throw NotConnected() }
            #expect(try await diary.connect(7, with: code, at: .now) == .connected)
            if !offersQuestions {
                try await diary.postgres.query("UPDATE telegram_links SET questions_offered_at = now()", logger: logger)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, pickBadge: pickBadge)
            var handlers = try Handlers.forTests(diary: diary)
            handlers.sortEntry = { await sorter.processEntry($0, mayDelete: $1) }
            handlers.patience = patience
            handlers.friendsBot = FriendsBot(
                TelegramBot(token: zoe.token, address: zoe.address), siteAddress: "https://bowlandpage.test",
                retry: .milliseconds(10), logger: logger)
            try await test(BotInChat(handlers: handlers, diary: diary, browser: browser, telegram: telegram))
        }
    }
}

private struct NotConnected: Error {}
