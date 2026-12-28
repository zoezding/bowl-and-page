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
            // The status alone doesn't tell this from a picture that Telegram can't fetch.
            let why = try? await response.body.collect(upTo: 4096)
            if let why, String(buffer: why).contains("message is not modified") { throw TelegramProblem.saysThatAlready }
            throw TelegramProblem.refused(status: Int(response.status.code))
        }
        return Data(try await response.body.collect(upTo: 1024 * 1024).readableBytesView)
    }
}

/// What the bot says at once.
struct BotMessage: Equatable, Sendable {
    var text: String
    /// The address of one that stands above the text. Telegram fetches it from there.
    var picture: String?
    var buttons: [[BotCall.Button]] = []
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
        /// The buttons of a row stand next to each other.
        var inline_keyboard: [[Button]]
    }
    struct Button: Encodable, Equatable, Sendable {
        var text: String
        /// Comes back when they press it. At most 64 bytes.
        var callback_data: String
    }
    /// https://core.telegram.org/bots/api#inputmediaphoto
    struct Photo: Encodable, Equatable, Sendable {
        var type = "photo"
        var media: String
        var caption: String
    }

    var method: String
    var chat_id: Int64?
    var message_id: Int64?
    var callback_query_id: String?
    var action: String?
    var text: String?
    var photo: String?
    var caption: String?
    var media: Photo?
    var reply_parameters: Original?
    var reply_markup: Buttons?
    var link_preview_options: [String: Bool]?

    private enum CodingKeys: CodingKey {
        case chat_id, message_id, callback_query_id, action, text, photo, caption, media, reply_parameters, reply_markup
        case link_preview_options
    }

    /// - Parameters:
    ///   - original: the message of theirs that this is about.
    ///   - ours: the message of ours whose place it takes. The buttons of that one go.
    ///   - keepsPicture: that one has the same picture, so only the words and the buttons change.
    static func say(
        _ message: BotMessage, in chat: Int64, about original: Int64? = nil, inPlaceOf ours: Int64? = nil,
        keepsPicture: Bool = false
    ) -> Self {
        var call = Self(
            method: ours == nil ? "sendMessage" : "editMessageText", chat_id: chat, message_id: ours,
            reply_parameters: original.map { .init(message_id: $0) },
            // An empty list takes away those of the message before.
            reply_markup: message.buttons.isEmpty && ours == nil ? nil : .init(inline_keyboard: message.buttons)
        )
        if keepsPicture {
            (call.method, call.caption) = ("editMessageCaption", message.text)
        } else if let picture = message.picture, ours == nil {
            (call.method, call.photo, call.caption) = ("sendPhoto", picture, message.text)
        } else if let picture = message.picture {
            // This also puts one where there was only text.
            (call.method, call.media) = ("editMessageMedia", .init(media: picture, caption: message.text))
        } else {
            (call.text, call.link_preview_options) = (message.text, ["is_disabled": true])
        }
        return call
    }

    static func say(_ text: String, in chat: Int64, about original: Int64? = nil, inPlaceOf ours: Int64? = nil) -> Self {
        say(BotMessage(text: text), in: chat, about: original, inPlaceOf: ours)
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
    /// They pressed twice, so the message has been changed already.
    case saysThatAlready

    /// Only then we know that a message didn't arrive, and that it can arrive later.
    static func isBusy(_ error: any Error) -> Bool {
        guard case refused(let status)? = error as? TelegramProblem else { return false }
        return status == 429 || status >= 500
    }

    /// Only the kind of error.
    static func reason(for error: any Error) -> String {
        (error as? TelegramProblem).map { "\($0)" } ?? "\(type(of: error))"
    }
}
