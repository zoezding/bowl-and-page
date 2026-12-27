import Hummingbird

/// Where Telegram sends what people write to our bot. No browser comes here, so there is no cookie, and no page
/// of ours it could come from. The secret says that it's Telegram.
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
        // In a group, everyone would read about someone's diary.
        guard let message = update.message, message.chat.type == "private" else { return Response(status: .ok) }
        let text = message.text ?? message.caption ?? ""
        let words = try await handlers.botReply(to: text, in: message.chat.id)
        return try BotReply(chat_id: message.chat.id, text: words).response(from: request, context: context)
    }
}

/// What we read of https://core.telegram.org/bots/api#update
private struct TelegramUpdate: Decodable {
    struct Message: Decodable {
        struct Chat: Decodable {
            var id: Int64
            var type: String
        }
        var chat: Chat
        /// Nil for a picture, a sticker or a voice message.
        var text: String?
        /// What someone wrote under a picture.
        var caption: String?
    }
    var message: Message?
}

/// Our answer may ask Telegram for something, so we don't have to call it for that.
private struct BotReply: ResponseEncodable {
    var method = "sendMessage"
    var chat_id: Int64
    var text: String
    var link_preview_options = ["is_disabled": true]
}
