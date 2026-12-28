import API
import Foundation

/// The small page in Settings about our bot. Like the rest of Settings, only for someone who is signed in.
extension Handlers {
    func connectTelegram(
        _ input: Operations.ConnectTelegram.Input
    ) async throws -> Operations.ConnectTelegram.Output {
        guard case .json(let body) = input.body, let bot = friendsBot?.name, let browser = Visitor.current.browser
        else { return .notFound }
        switch try await diary.linkToTelegram(in: browser, tickedIn: tickedIn(body.start), at: .now) {
        case .code(let code, let satDown):
            if let satDown { tellZoe("\(satDown) sat down.") }
            return .ok(.init(body: .json(.init(link: "https://t.me/\(bot)?start=\(code.text)"))))
        case .connected: return .ok(.init(body: .json(.init())))
        case .ticksMissing: return .forbidden
        case nil: return .notFound
        }
    }

    func disconnectTelegram(
        _ input: Operations.DisconnectTelegram.Input
    ) async throws -> Operations.DisconnectTelegram.Output {
        guard let browser = Visitor.current.browser, try await diary.disconnectTelegram(in: browser, at: .now)
        else { return .notFound }
        return .noContent
    }
}

/// What the bot answers.
extension Handlers {
    /// - Parameter chat: Telegram's number of it.
    func botReply(to text: String, in chat: Int64) async throws -> String {
        // Someone may be in danger, whether or not we know them.
        if let help = safety.message(for: safety.look(at: text)) { return withoutMarks(help) }
        let words = replies.telegram
        switch ToTheBot(text) {
        case .start(let code):
            switch try await diary.connect(chat, with: code, at: .now) {
            case .connected: return words.connected
            case .toAnotherDiary: return words.toAnotherDiary
            case .toNone: return words.notConnected
            }
        case .stop: return try await diary.disconnect(chat) ? words.stopped : words.notConnected
        case .week:
            guard let bot = friendsBot, let week = try await diary.latestWeek(in: chat, at: .now)
            else { return words.notConnected }
            return words.summary(of: shown(week), siteAddress: bot.siteAddress)
        case .words: return try await diary.isConnected(chat) ? words.notYet : words.notConnected
        }
    }
}

extension Handlers {
    /// What our bot sends by itself on Monday. Nil without a bot, and when nothing in the week is counted.
    func message(about week: Week) -> String? {
        let page = shown(week)
        guard let bot = friendsBot, page.counts != nil else { return nil }
        return replies.telegram.summary(of: page, siteAddress: bot.siteAddress)
    }
}

/// What someone can send to the bot.
enum ToTheBot: Equatable {
    /// They pressed Start. The code is nil when they didn't come from a link of ours.
    case start(TelegramCode?)
    case stop
    case week
    case words

    init(_ text: String) {
        let parts = text.split(whereSeparator: \.isWhitespace)
        // The name of the bot can stand behind a command, such as "/stop@bowl_and_page_bot".
        switch parts.first?.prefix(while: { $0 != "@" }).lowercased() {
        case "/start": self = .start(parts.count > 1 ? TelegramCode(String(parts[1])) : nil)
        case "/stop": self = .stop
        case "/week": self = .week
        default: self = .words
        }
    }
}

/// In our messages, `**` stands around what is bold, and `[name](address)` is a link. Telegram makes a link of
/// such a name by itself.
func withoutMarks(_ text: String) -> String {
    text.replacing("**", with: "").replacing(/\[([^\]]*)\]\([^)]*\)/) { $0.1 }
}
