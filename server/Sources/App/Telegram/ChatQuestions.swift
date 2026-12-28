import Crypto
import EntryReader
import Foundation

/// The question of a badge in the chat. Each choice is a button, and after a press the message changes.
extension Handlers {
    /// They pressed one. A right one colours the badge in, as on the page.
    ///
    /// - Parameter message: ours, with the question.
    func botAnswer(
        to choice: ChoiceInChat, press: String, under message: TelegramUpdate.Message
    ) async throws -> BotAnswer {
        let chat = message.chat.id, words = replies.telegram
        guard let found = try await diary.entry(choice.entry, in: chat, at: .now) else {
            return BotAnswer(call: .received(press)) {
                await friendsBot?.ask(for: .say(words.notConnected, in: chat))
            }
        }
        guard !found.latest.areBadgesStopped else { return BotAnswer(call: .received(press, saying: words.paused)) }
        guard let badge = found.entry?.badge, let (question, pressed) = find(choice, under: badge) else {
            return BotAnswer(call: .received(press, saying: words.changed))
        }
        // Once it's in colour, a press only brings the message up to date.
        if badge.colouredOn == nil {
            let answer = Answer(
                entry: choice.entry, badge: badge.id, question: question.id, choice: pressed.words,
                isRight: pressed.isRight)
            try await diary.save(answer, in: chat, at: .now)
        }
        return BotAnswer(call: .received(press)) {
            // What is in the diary by now. Then it doesn't matter which of two quick presses gets here first.
            guard let now = try await diary.entry(choice.entry, in: chat, at: .now) else { return }
            await friendsBot?.say(
                whatIsSaved(now, asking: question), in: chat, inPlaceOf: message.message_id,
                keepsPicture: message.caption != nil && now.entry?.badge?.colouredOn == nil)
        }
    }

    /// Nil when the entry brings another badge by now.
    private func find(_ choice: ChoiceInChat, under badge: EntryBadge) -> (Question, Question.Choice)? {
        for question in [badge.ownQuestion].compactMap({ $0 }) + questions.all(for: badge.id) {
            let pressed = question.choices.first { ChoiceInChat($0, of: question, about: choice.entry) == choice }
            if let pressed { return (question, pressed) }
        }
        return nil
    }

    /// The badge an entry brought, with its picture and what comes after it: its question, or once it's in colour, its
    /// lesson.
    ///
    /// - Parameter question: the one that is there already. Nil for a new message.
    func inChat(
        _ badge: EntryBadge, of entry: UUID, asking question: Question?, healthNotes: Set<EntryReading.HealthNote>
    ) -> BotMessage? {
        var badge = badge
        // Nobody can tap their own words in a chat.
        if badge.ownQuestion?.isTapped == true { badge.ownQuestion = nil }
        guard let shown = asked(badge, healthNotes: healthNotes) else { return nil }
        func picture(_ side: String) -> String { address(of: "/badges/\(side)/\(badge.id).png") }

        if let coloured = shown.coloured {
            return BotMessage(
                text: """
                    \(shown.name)
                    Coloured in on \(weekdayAndDate(coloured.date)).
                    \(coloured.lesson.joined(separator: " "))

                    Read the page: \(address(of: "/almanac/\(badge.id)"))
                    """,
                picture: picture("colour"))
        }
        guard let question = question ?? questions.question(shown.question.id, for: badge.id, own: badge.ownQuestion)
        else { return nil }
        let wrong = badge.answers.filter { $0.question == question.id && !$0.isElsewhere }.compactMap(\.choice)
        var parts = ["\(shown.name)\n\(shown.summary)", question.text]
        if let hint = wrong.last.flatMap(question.choice)?.says { parts.append(hint) }
        return BotMessage(
            text: parts.joined(separator: "\n\n"),
            picture: picture("outline"),
            // A choice can be as long as a line, so each has its own.
            buttons: question.choices.filter { !wrong.contains($0.words) }.map {
                [.init(text: $0.words, callback_data: ChoiceInChat($0, of: question, about: entry).data)]
            })
    }
}

/// What the button of a choice carries. There is room for 64 bytes, and a choice can be longer, so this has a hash of
/// it. When someone corrects their entry, a button from before can't stand for another choice.
struct ChoiceInChat: Equatable {
    /// The one that brought the badge.
    var entry: UUID
    private var hash: String

    init(_ choice: Question.Choice, of question: Question, about entry: UUID) {
        self.entry = entry
        hash = SHA256.hash(data: Data("\(question.id) \(choice.words)".utf8)).prefix(8)
            .map { String(format: "%02x", $0) }.joined()
    }

    /// Nil for any other button.
    init?(_ data: String?) {
        let parts = (data ?? "").split(separator: " ")
        guard parts.count == 2, let entry = UUID(uuidString: String(parts[0])) else { return nil }
        (self.entry, hash) = (entry, String(parts[1]))
    }

    var data: String { "\(entry.uuidString) \(hash)" }
}
