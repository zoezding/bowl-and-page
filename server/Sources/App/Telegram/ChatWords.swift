import API
import Foundation

/// The words of the bot about an entry. They are made of the same parts as the page shows beside it. The fixed ones
/// are in `content/replies.json`.
extension Handlers {
    /// - Parameter answer: with an entry that is sorted.
    func whatIsSaved(_ answer: AnswerInChat) -> String {
        guard let first = answer.latest.days.first?.entries.first else { return replies.telegram.saved }
        let entry = shown(first, in: answer.latest)
        // Then nothing else.
        if let help = entry.help { return withoutMarks(help) }

        var parts = [saved(answer)]
        if let badge = entry.badge {
            var lines = [badge.name, badge.summary]
            if badge.coloured == nil { lines.append("\(replies.telegram.question) \(address(of: "/today"))") }
            parts.append(lines.joined(separator: "\n"))
        }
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
        return parts.joined(separator: "\n\n")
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

    /// A page of the book under it, if there is one. In a chat, a link is an address.
    func whatToRead(_ notSaved: Components.Schemas.NotSaved) -> String {
        guard let link = notSaved.link else { return notSaved.reply }
        return "\(notSaved.reply)\n\n\(link.name)\n\(address(of: link.to))"
    }

    /// The same sentence as on the page.
    func isTooLong(by over: Int) -> String {
        "That’s \(over) \(over == 1 ? "character" : "characters") over. Try one meal at a time."
    }

    private func address(of page: String) -> String {
        (friendsBot?.siteAddress ?? "") + page
    }
}

/// Such as "Saturday, December 26", for a day such as "2026-12-26".
private func weekdayAndDate(_ date: String) -> String {
    guard let noon = moment(on: date, at: 12 * 60, in: .gmt) else { return date }
    let style = Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: .gmt)
    return noon.formatted(style.weekday(.wide).month(.wide).day())
}

/// In our messages, `**` stands around what is bold, and `[name](address)` is a link. Telegram makes a link of
/// such a name by itself.
func withoutMarks(_ text: String) -> String {
    text.replacing("**", with: "").replacing(/\[([^\]]*)\]\([^)]*\)/) { $0.1 }
}
