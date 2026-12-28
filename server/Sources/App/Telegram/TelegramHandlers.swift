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

/// What we answer Telegram at once, and what takes longer.
struct BotAnswer: Sendable {
    var call: BotCall?
    /// Starts when the answer is on its way.
    var afterwards: (@Sendable () async throws -> Void)?
}

/// What the bot does with everything someone sends it. The words of its answers are in `ChatWords.swift`.
extension Handlers {
    private static let yes = "yes", no = "no"

    func botAnswer(to update: TelegramUpdate) async throws -> BotAnswer {
        // In a group, everyone would read about someone's diary.
        if let press = update.callback_query, let question = press.message, question.chat.type == "private" {
            return try await botAnswer(to: press, under: question)
        }
        guard let message = update.message, message.chat.type == "private" else { return BotAnswer() }
        let chat = message.chat.id, sent = ToTheBot(message.text), words = replies.telegram
        var entry = ChatEntry(
            words: message.text ?? "", chat: chat, key: "message \(update.update_id)", message: message.message_id,
            repliesTo: message.reply_to_message?.message_id, isNoMeal: words.isNoMeal(message.text ?? ""))
        let sentAt = message.sentAt(now: .now)

        // Someone may be in danger, whether or not we know them.
        if let help = safety.message(for: safety.look(at: message.text ?? message.caption ?? "")) {
            // This is saved like any other entry, but the message doesn't wait for that. Nothing comes after it.
            entry.message = nil
            return BotAnswer(call: .say(withoutMarks(help), in: chat)) { [entry] in
                if sent == .words { _ = try await diary.save(entry, at: sentAt) }
            }
        }
        switch sent {
        case .start(let code):
            switch try await diary.connect(chat, with: code, at: .now) {
            case .connected: return BotAnswer(call: .say(words.connected, in: chat))
            case .toAnotherDiary: return BotAnswer(call: .say(words.toAnotherDiary, in: chat))
            case .toNone: return BotAnswer(call: .say(words.notConnected, in: chat))
            }
        case .stop:
            return BotAnswer(
                call: .say(try await diary.disconnect(chat) ? words.stopped : words.notConnected, in: chat))
        case .week:
            guard let bot = friendsBot, let week = try await diary.latestWeek(in: chat, at: .now) else {
                return BotAnswer(call: .say(words.notConnected, in: chat))
            }
            return BotAnswer(call: .say(words.summary(of: shown(week), siteAddress: bot.siteAddress), in: chat))
        case .today, .badges:
            guard let today = try await diary.today(in: chat, at: .now) else {
                return BotAnswer(call: .say(words.notConnected, in: chat))
            }
            return BotAnswer(call: .say(sent == .today ? whatIsWritten(today) : whereBadgesAre(today), in: chat))
        case .undo:
            let undone = try await diary.undoLast(in: chat, for: message.message_id, at: .now)
            return BotAnswer(call: .say(undone.map(whatIsUndone) ?? words.notConnected, in: chat))
        case .words, .tooLong, .anotherCommand, .noWords:
            guard try await diary.isConnected(chat) else {
                return BotAnswer(call: .say(words.notConnected, in: chat))
            }
        }
        switch sent {
        case .tooLong(let over): return BotAnswer(call: .say(isTooLong(by: over), in: chat, about: message.message_id))
        case .anotherCommand: return BotAnswer(call: .say(replies.unreadable, in: chat, about: message.message_id))
        case .noWords: return BotAnswer(call: .say(words.wordsOnly, in: chat, about: message.message_id))
        case .start, .stop, .week, .today, .badges, .undo, .words: break
        }
        switch try await diary.save(entry, at: sentAt) {
        case .new(_, isSorted: true): return BotAnswer(call: .say(words.saved, in: chat))
        case .new(let id, isSorted: false):
            return BotAnswer(call: .isTyping(in: chat)) { try await tell(about: id, in: chat, message.message_id) }
        // Telegram sends a message again when our answer got lost.
        case .before, .nowhere: return BotAnswer()
        }
    }

    /// They pressed a button. Under “Did you eat this?” we kept nothing of what they wrote, but Telegram sends it along.
    private func botAnswer(
        to press: TelegramUpdate.Press, under question: TelegramUpdate.Message
    ) async throws -> BotAnswer {
        let chat = question.chat.id, words = replies.telegram
        if let choice = ChoiceInChat(press.data) {
            return try await botAnswer(to: choice, press: press.id, under: question)
        }
        if let button = MealButton(press.data) {
            return try await botAnswer(to: button, press: press.id, under: question)
        }
        guard press.data == Self.yes else {
            return BotAnswer(call: .received(press.id)) {
                guard press.data == Self.no else { return }
                await friendsBot?.ask(for: .say(words.notSaved, in: chat, inPlaceOf: question.message_id))
            }
        }
        guard let original = question.reply_to_message, let text = original.text else {
            // They have deleted it.
            return BotAnswer(call: .received(press.id)) {
                await friendsBot?.ask(for: .say(replies.unreadable, in: chat))
            }
        }
        let entry = ChatEntry(
            words: text, chat: chat, key: "yes \(original.message_id) \(original.date)", message: original.message_id,
            ateIt: true)
        switch try await diary.save(entry, at: .now) {
        case .new(let id, _):
            return BotAnswer(call: .received(press.id, saying: words.saved)) {
                try await tell(about: id, in: chat, original.message_id, inPlaceOf: question.message_id)
            }
        // They pressed twice.
        case .before: return BotAnswer(call: .received(press.id))
        case .nowhere:
            return BotAnswer(call: .received(press.id)) {
                await friendsBot?.ask(for: .say(words.notConnected, in: chat))
            }
        }
    }

    /// Lets Claude sort it, and says in the chat what came of it.
    ///
    /// - Parameters:
    ///   - message: the number of theirs.
    ///   - question: the number of ours that they said yes to. The answer takes its place, and the entry stays.
    private func tell(about id: UUID, in chat: Int64, _ message: Int64, inPlaceOf question: Int64? = nil) async throws {
        switch await sort(id, within: patience, hasToStay: question != nil) {
        case .saved:
            guard let answer = try await diary.takeAnswer(about: id, at: .now) else { return }
            await friendsBot?.say(whatIsSaved(answer), in: chat, inPlaceOf: question)
            try await offerQuestions(after: id, in: chat)
        case .waits:
            // They may have taken it back by now.
            guard try await diary.entry(id, in: chat, at: .now)?.entry != nil else { return }
            await friendsBot?.say(BotMessage(text: replies.telegram.stillSorting), in: chat, inPlaceOf: question)
        case .notSaved(let reading):
            guard let notSaved = replies.answer(to: reading) else { return }
            var reply = BotMessage(text: whatToRead(notSaved))
            if notSaved.offer == .meal {
                reply.buttons = [
                    [
                        .init(text: replies.telegram.yes, callback_data: Self.yes),
                        .init(text: replies.telegram.no, callback_data: Self.no),
                    ]
                ]
            }
            // Telegram shows which message it is about, and sends that one along when they press a button.
            await friendsBot?.say(reply, in: chat, about: message)
        }
    }

    /// The second message, after “Still sorting it out.” Also the first one, when the server stopped before it could
    /// say anything.
    func answerWhatIsDue(at now: Date = .now) async throws {
        for id in try await diary.entriesToAnswer(at: now) {
            // Only one of two servers gets it.
            guard let answer = try await diary.takeAnswer(about: id, at: now) else { continue }
            await friendsBot?.say(whatIsSaved(answer), in: answer.chat, about: answer.message)
            try await offerQuestions(after: id, in: answer.chat)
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
    case today, week, badges, undo, stop
    /// Anything else that starts with a slash.
    case anotherCommand
    case words
    case tooLong(by: Int)
    /// A photo, a voice message or a sticker.
    case noWords

    /// `/start` isn't here, because it can have a code.
    static let commands: [String: Self] = [
        "/today": .today, "/week": .week, "/badges": .badges, "/undo": .undo, "/stop": .stop,
    ]

    init(_ text: String?) {
        let parts = (text ?? "").split(whereSeparator: \.isWhitespace)
        guard let text, let first = parts.first else {
            self = .noWords
            return
        }
        // The name of the bot can stand behind a command, such as "/stop@bowl_and_page_bot".
        switch first.prefix(while: { $0 != "@" }).lowercased() {
        case "/start": self = .start(parts.count > 1 ? TelegramCode(String(parts[1])) : nil)
        case let command where command.hasPrefix("/"): self = Self.commands[command] ?? .anotherCommand
        default:
            let over = text.utf16.count - Entry.longest
            self = over > 0 ? .tooLong(by: over) : .words
        }
    }
}
