import EntryReader
import Foundation

/// What the buttons about mealtimes do: “I didn’t eat”, and whether the bot asks at all.
extension Handlers {
    /// - Parameter message: ours, with the button.
    func botAnswer(
        to button: MealButton, press: String, under message: TelegramUpdate.Message
    ) async throws -> BotAnswer {
        let chat = message.chat.id, words = replies.telegram
        func isNowInItsPlace(_ text: String) -> BotAnswer {
            BotAnswer(call: .received(press)) {
                await friendsBot?.say(BotMessage(text: text), in: chat, inPlaceOf: message.message_id)
            }
        }
        guard try await diary.isConnected(chat) else {
            return BotAnswer(call: .received(press)) {
                await friendsBot?.ask(for: .say(words.notConnected, in: chat))
            }
        }
        switch button {
        case .ask:
            guard let asked = try await diary.askAtMealtimes(true, in: chat, at: .now) else { return BotAnswer() }
            guard !asked.areBadgesStopped else { return BotAnswer(call: .received(press, saying: words.paused)) }
            return isNowInItsPlace(whenItAsks(asked))
        case .doNotAsk:
            _ = try await diary.askAtMealtimes(false, in: chat, at: .now)
            return isNowInItsPlace("\(words.notAsking) \(address(of: "/settings/telegram"))")
        case .noMeal(let question):
            // The same for the same question, so pressing twice saves it once.
            let entry = ChatEntry(
                words: words.noMeal, chat: chat, key: "no \(question.meal) \(question.day)", isNoMeal: true,
                question: question)
            guard try await diary.save(entry, at: .now) != .nowhere else {
                return BotAnswer(call: .received(press, saying: words.tooLate))
            }
            return isNowInItsPlace(
                "\(words.question(about: question.meal))\n\n\(words.savedAs): “\(words.noMeal)”.")
        }
    }

    /// Once, after the first entry from the chat.
    func offerQuestions(after entry: UUID, in chat: Int64) async throws {
        guard try await diary.takeOffer(after: entry, in: chat, at: .now) else { return }
        let words = replies.telegram
        await friendsBot?.say(
            BotMessage(
                text: words.offer,
                buttons: [
                    [
                        .init(text: words.askMe, callback_data: MealButton.ask.data),
                        .init(text: words.no, callback_data: MealButton.doNotAsk.data),
                    ]
                ]), in: chat)
    }

    /// Which question comes when, and where to change that.
    private func whenItAsks(_ asked: AskedInChat) -> String {
        let times = asked.meals.map { meal in
            let start = Date(timeIntervalSince1970: Double(asked.mealtimes[meal]) * 60 + MealtimeQuestions.wait)
            return "\(meal) at \(time(of: start, in: .gmt))"
        }
        let list = times.count > 1 ? "\(times.dropLast().joined(separator: ", ")) and \(times.last ?? "")" : times.joined()
        return """
            \(replies.telegram.asking.replacing("{meals}", with: list))

            \(replies.telegram.changeTimes)
            \(address(of: "/settings/telegram"))
            """
    }
}

/// What a button about mealtimes carries.
enum MealButton: Equatable {
    case ask, doNotAsk
    case noMeal(MealtimeQuestion)

    /// Nil for any other button.
    init?(_ data: String?) {
        let parts = (data ?? "").split(separator: " ").map(String.init)
        switch parts.first {
        case "ask" where parts.count == 1: self = .ask
        case "quiet" where parts.count == 1: self = .doNotAsk
        case "none" where parts.count == 3:
            guard let meal = Mealtimes.Meal(rawValue: parts[1]), moment(on: parts[2], at: 0, in: .gmt) != nil
            else { return nil }
            self = .noMeal(MealtimeQuestion(meal: meal, day: parts[2]))
        default: return nil
        }
    }

    var data: String {
        switch self {
        case .ask: "ask"
        case .doNotAsk: "quiet"
        case .noMeal(let question): "none \(question.meal.rawValue) \(question.day)"
        }
    }
}
