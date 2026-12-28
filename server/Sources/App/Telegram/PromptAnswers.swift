import EntryReader
import Foundation

/// What the buttons about meals do: “I didn’t eat”, and whether the bot asks at all.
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
        case .ask(let atMealtimes, let afterMeals):
            let asked = try await diary.turnOnQuestions(
                atMealtimes: atMealtimes, afterMeals: afterMeals, in: chat, at: .now)
            guard let asked else { return BotAnswer() }
            guard !asked.areBadgesStopped else { return BotAnswer(call: .received(press, saying: words.paused)) }
            let parts = [
                atMealtimes ? words.asking.replacing("{meals}", with: whenItAsks(asked)) : nil,
                afterMeals ? words.askingAfterMeals : nil,
                "\(words.changeThat) \(address(of: "/settings/telegram"))",
            ]
            return isNowInItsPlace(parts.compactMap { $0 }.joined(separator: "\n\n"))
        case .doNotAsk:
            try await diary.turnOffQuestions(in: chat)
            return isNowInItsPlace("\(words.notAsking) \(address(of: "/settings/telegram"))")
        case .noMeal(let question):
            // The same for the same question, so pressing twice saves it once.
            let entry = ChatEntry(
                words: words.noMeal, chat: chat, key: "no \(question.meal) \(question.day)", isNoMeal: true,
                question: question)
            guard try await diary.save(entry, at: .now) != .nowhere else {
                return BotAnswer(call: .received(press, saying: words.tooLate))
            }
            return isNowInItsPlace("\(words.text(of: question))\n\n\(words.savedAs): “\(words.noMeal)”.")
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
                        (words.atMealtimes, MealButton.ask(atMealtimes: true, afterMeals: false)),
                        (words.afterMeals, .ask(atMealtimes: false, afterMeals: true)),
                    ],
                    [(words.both, .ask(atMealtimes: true, afterMeals: true)), (words.no, .doNotAsk)],
                ].map { $0.map { .init(text: $0, callback_data: $1.data) } }), in: chat)
    }

    /// Such as "lunch at 12:30 and dinner at 18:30".
    private func whenItAsks(_ asked: AskedInChat) -> String {
        let times = asked.meals.map { meal in
            let start = Date(timeIntervalSince1970: Double(asked.mealtimes[meal]) * 60 + BotPrompts.wait)
            return "\(meal) at \(time(of: start, in: .gmt))"
        }
        return times.count > 1 ? "\(times.dropLast().joined(separator: ", ")) and \(times.last ?? "")" : times.joined()
    }
}

/// What a button about meals carries.
enum MealButton: Equatable {
    /// Whatever is false stays as it is.
    case ask(atMealtimes: Bool, afterMeals: Bool)
    case doNotAsk
    case noMeal(BotPrompt)

    /// Nil for any other button.
    init?(_ data: String?) {
        switch data {
        case "ask": self = .ask(atMealtimes: true, afterMeals: false)
        case "ask after": self = .ask(atMealtimes: false, afterMeals: true)
        case "ask both": self = .ask(atMealtimes: true, afterMeals: true)
        case "quiet": self = .doNotAsk
        default:
            let parts = (data ?? "").split(separator: " ").map(String.init)
            guard parts.count == 3, parts[0] == "none", let meal = Mealtimes.Meal(rawValue: parts[1]),
                moment(on: parts[2], at: 0, in: .gmt) != nil
            else { return nil }
            self = .noMeal(BotPrompt(meal: meal, day: parts[2]))
        }
    }

    var data: String {
        switch self {
        case .ask(let atMealtimes, let afterMeals): afterMeals ? atMealtimes ? "ask both" : "ask after" : "ask"
        case .doNotAsk: "quiet"
        case .noMeal(let question): "none \(question.meal.rawValue) \(question.day)"
        }
    }
}
