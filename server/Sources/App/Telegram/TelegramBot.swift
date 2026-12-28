import AsyncHTTPClient
import Foundation

/// One of our two bots, as Telegram knows it.
struct TelegramBot: Sendable {
    let token: String
    /// Tests have one of their own.
    var address = "https://api.telegram.org"
    var patience: Duration = .seconds(10)

    /// Uses one of the methods on https://core.telegram.org/bots/api and gives back its answer. An error
    /// goes into the log only as `reason(for:)`: the address has the token in it.
    @discardableResult
    func ask(_ method: String, _ fields: some Encodable) async throws -> Data {
        var request = HTTPClientRequest(url: "\(address)/bot\(token)/\(method)")
        request.method = .POST
        request.headers.add(name: "content-type", value: "application/json")
        request.body = .bytes(try JSONEncoder().encode(fields))
        let response = try await HTTPClient.shared.execute(request, timeout: .init(patience))
        guard response.status == .ok else {
            throw TelegramProblem.refused(status: Int(response.status.code))
        }
        return Data(try await response.body.collect(upTo: 1024 * 1024).readableBytesView)
    }
}

/// One thing we ask Telegram for. Whatever is nil isn't sent.
struct BotCall: Encodable, Equatable, Sendable {
    /// https://core.telegram.org/bots/api#replyparameters
    struct Original: Encodable, Equatable, Sendable {
        var message_id: Int64
        /// They may have deleted it.
        var allow_sending_without_reply = true
    }
    /// https://core.telegram.org/bots/api#inlinekeyboardmarkup
    struct Buttons: Encodable, Equatable, Sendable {
        var inline_keyboard: [[Button]]
    }
    struct Button: Encodable, Equatable, Sendable {
        var text: String
        /// Comes back when they press it.
        var callback_data: String
    }

    let method: String
    var chat_id: Int64?
    var message_id: Int64?
    var callback_query_id: String?
    var action: String?
    var text: String?
    var reply_parameters: Original?
    var reply_markup: Buttons?
    var link_preview_options: [String: Bool]?

    private enum CodingKeys: CodingKey {
        case chat_id, message_id, callback_query_id, action, text, reply_parameters, reply_markup, link_preview_options
    }

    /// - Parameter original: the message of theirs that this is about.
    static func say(_ text: String, in chat: Int64, about original: Int64? = nil, offering buttons: [Button] = []) -> Self {
        .init(
            method: "sendMessage", chat_id: chat, text: text,
            reply_parameters: original.map { .init(message_id: $0) },
            reply_markup: buttons.isEmpty ? nil : .init(inline_keyboard: [buttons]),
            link_preview_options: ["is_disabled": true]
        )
    }

    /// Gives a message of ours other words, and takes its buttons away.
    static func change(_ message: Int64, in chat: Int64, to text: String) -> Self {
        .init(
            method: "editMessageText", chat_id: chat, message_id: message, text: text,
            reply_markup: .init(inline_keyboard: []), link_preview_options: ["is_disabled": true]
        )
    }

    /// "typing…", for five seconds or until the bot says something.
    static func isTyping(in chat: Int64) -> Self {
        .init(method: "sendChatAction", chat_id: chat, action: "typing")
    }

    /// A press on a button has arrived. Without this it keeps turning. The text shows for a moment.
    static func received(_ press: String, saying text: String? = nil) -> Self {
        .init(method: "answerCallbackQuery", callback_query_id: press, text: text)
    }
}

enum TelegramProblem: Error {
    /// 401 and 404 are a wrong token. 400 is a wrong chat, or a webhook without HTTPS. 403 is a chat that
    /// Zoe hasn't started.
    case refused(status: Int)

    /// Only the kind of error.
    static func reason(for error: any Error) -> String {
        (error as? TelegramProblem).map { "\($0)" } ?? "\(type(of: error))"
    }
}
