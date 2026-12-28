import Foundation
import Hummingbird

/// Where Telegram sends what people do in the chat with our bot. No browser comes here, so there is no cookie, and
/// no page of ours it could come from. The secret says that it's Telegram.
///
/// Telegram can hold the next message back until we have answered this one. So we answer at once, and work after
/// that: someone in danger must not wait until Claude has read their lunch.
func addTelegram(to router: some RouterMethods<AppRequestContext>, bot: FriendsBot, handlers: Handlers) {
    router.post("/telegram/webhook") { request, context -> Response in
        guard bot.isSecret(request.headers[.init("X-Telegram-Bot-Api-Secret-Token")!]) else {
            throw HTTPError(.forbidden)
        }
        guard let update = try? await request.decode(as: TelegramUpdate.self, context: context) else {
            // After any other answer Telegram would send it again, and it would be as wrong as before.
            context.logger.error("Could not read what Telegram sent")
            return Response(status: .ok)
        }
        let answer = try await handlers.botAnswer(to: update)
        if let afterwards = answer.afterwards {
            Task { [logger = context.logger] in
                do {
                    try await afterwards()
                } catch {
                    logger.error("Could not answer an entry in Telegram", metadata: ["why": "\(type(of: error))"])
                }
            }
        }
        guard let call = answer.call else { return Response(status: .ok) }
        return try AnswerToTelegram(call: call).response(from: request, context: context)
    }
}

/// What we read of https://core.telegram.org/bots/api#update
struct TelegramUpdate: Decodable {
    struct Message: Decodable {
        struct Chat: Decodable {
            var id: Int64
            var type: String
        }
        /// Its number in the chat.
        var message_id: Int64
        /// When it was sent, in seconds since 1970.
        var date: Int64
        var chat: Chat
        /// Nil for a photo, a sticker or a voice message.
        var text: String?
        /// What someone wrote under a photo.
        var caption: String?
        var reply_to_message: Original?

        /// Telegram keeps a message for us while we are away, so this can be long ago. But it only knows whole seconds,
        /// and those would put two quick messages in any order. One from just now goes by our own clock.
        func sentAt(now: Date) -> Date {
            let sentAt = Date(timeIntervalSince1970: Double(date))
            return now.timeIntervalSince(sentAt) < 60 ? now : sentAt
        }
    }
    /// The message that another one answers.
    struct Original: Decodable {
        var message_id: Int64
        var date: Int64
        var text: String?
    }
    /// Someone pressed a button under a message of ours.
    struct Press: Decodable {
        var id: String
        /// Ours, with the button.
        var message: Message?
        var data: String?
    }

    var update_id: Int64
    var message: Message?
    var callback_query: Press?
}

/// Our answer can ask Telegram for one thing, so we don't have to call it for that. We never hear whether it worked.
private struct AnswerToTelegram: ResponseEncodable {
    var call: BotCall

    func encode(to encoder: any Encoder) throws {
        enum Key: CodingKey { case method }
        try call.encode(to: encoder)
        var container = encoder.container(keyedBy: Key.self)
        try container.encode(call.method, forKey: .method)
    }
}
