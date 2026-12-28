import API
import Foundation

/// The words of the bot about an entry. They are made of the same parts as the page shows beside it. The fixed ones
/// are in `content/replies.json`.
extension Handlers {
    /// - Parameters:
    ///   - answer: with an entry that is sorted.
    ///   - question: the one that this message has already. Nil for a new message.
    func whatIsSaved(_ answer: AnswerInChat, asking question: Question? = nil) -> BotMessage {
        guard let first = answer.entry else { return BotMessage(text: replies.telegram.saved) }
        let entry = shown(first, in: answer.latest)
        // Then nothing else.
        if let help = entry.help { return BotMessage(text: withoutMarks(help)) }

        var parts = [saved(answer)]
        if let food = entry.newFood { parts.append("\(food.name)\nNew food. \(food.fact)") }
        if let hidden = entry.hidden { parts.append("\(hidden.name)\n\(hidden.why)") }
        if let next = entry.next {
            parts.append(
                """
                Nothing new in this one. Next in the book: \(next.name). \(next.summary)
                \(address(of: "/almanac/\(next.id)"))
                """)
        }
        if let line = entry.askADoctor { parts.append(line) }
        // There is none while badges are stopped.
        let badge = entry.badge.flatMap { _ in first.badge }.flatMap {
            inChat($0, of: first.id, asking: question, healthNotes: answer.latest.healthNotes)
        }
        // Last, so its question is right above the buttons.
        if let badge { parts.append(badge.text) }
        return BotMessage(text: parts.joined(separator: "\n\n"), picture: badge?.picture, buttons: badge?.buttons ?? [])
    }

    /// “Saved.”, and with it the day and the time, unless that is when they wrote it.
    private func saved(_ answer: AnswerInChat) -> String {
        // The page has the latest day first.
        let days = answer.latest.days.reversed().filter { !$0.entries.isEmpty }
        guard days.contains(where: { !$0.entries[0].isAboutNow }) else { return replies.telegram.saved }
        let places = days.map { day in
            "\(day.date == answer.today ? "today" : weekdayAndDate(day.date)), \(day.entries[0].time)"
        }
        return "Saved to \(places.joined(separator: " and to "))."
    }

    /// Each entry of today with its time, as the page has them.
    func whatIsWritten(_ latest: LatestDays) -> String {
        guard let day = latest.days.first else { return replies.telegram.nothingToday }
        let link = "\(replies.telegram.wholeDay) \(address(of: "/today"))"
        // Telegram takes 4096 characters. The rest of the message needs less than 200.
        var lines: [String] = [], room = 3900
        for entry in day.entries.reversed() {
            let line = "\(entry.time) \(entry.words)"
            room -= line.utf16.count + 1
            guard room >= 0 else { break }
            lines.insert(line, at: 0)
        }
        var date = weekdayAndDate(day.date)
        if lines.count < day.entries.count { date += "\nThe last \(lines.count) of \(day.entries.count):" }
        return [date, lines.joined(separator: "\n"), link].joined(separator: "\n\n")
    }

    func whereBadgesAre(_ latest: LatestDays) -> String {
        guard !latest.areBadgesStopped else { return replies.telegram.paused }
        return "\(replies.telegram.badges)\n\(address(of: "/almanac"))"
    }

    /// With their words, so they see which entry it was and can send it again.
    func whatIsUndone(_ undone: Undone) -> String {
        switch undone {
        case .entry(let words): "\(replies.telegram.undone): “\(words)”."
        case .before: "\(replies.telegram.undone)."
        case .nothing: replies.telegram.nothingToUndo
        }
    }

    /// A page of the book under it, if there is one. In a chat, a link is an address.
    func whatToRead(_ notSaved: Components.Schemas.NotSaved) -> String {
        guard let link = notSaved.link else { return notSaved.reply }
        return "\(notSaved.reply)\n\n\(link.name)\n\(address(of: link.to))"
    }

    /// The same sentence as on the page.
    func isTooLong(by over: Int) -> String {
        "That’s \(over) \(over == 1 ? "character" : "characters") over. Try one meal at a time."
    }

    func address(of page: String) -> String {
        (friendsBot?.siteAddress ?? "") + page
    }
}

/// Such as "Saturday, December 26", for a day such as "2026-12-26".
func weekdayAndDate(_ date: String) -> String {
    guard let noon = moment(on: date, at: 12 * 60, in: .gmt) else { return date }
    let style = Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: .gmt)
    return noon.formatted(style.weekday(.wide).month(.wide).day())
}

/// In our messages, `**` stands around what is bold, and `[name](address)` is a link. Telegram makes a link of
/// such a name by itself.
func withoutMarks(_ text: String) -> String {
    text.replacing("**", with: "").replacing(/\[([^\]]*)\]\([^)]*\)/) { $0.1 }
}
