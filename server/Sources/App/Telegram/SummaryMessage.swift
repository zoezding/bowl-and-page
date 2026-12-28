import API
import EntryReader
import Foundation
import Logging
import PostgresNIO

extension Replies.Telegram {
    /// A week as a message: what turned up, the question for next week, and a link to the page.
    func summary(of week: Components.Schemas.Week, siteAddress: String) -> String {
        guard week.stopped != true else { return paused }
        let link = "\(siteAddress)/week/\(week.days[0].date)"
        var parts = [nameOfWeek(week.days.map(\.date))]
        if let counts = week.counts {
            parts.append(counts.map(\.words).joined())
            if let notice = week.notice { parts.append("\(toNotice) \(notice.question) \(notice.from)") }
            parts.append("\(wholeWeek) \(link)")
        } else {
            parts.append("\(noSummary) \(link)")
        }
        return parts.joined(separator: "\n\n")
    }
}

/// "December 21 to 27", and "December 28 to January 3", like at the top of the page.
func nameOfWeek(_ days: [String]) -> String {
    let months = [
        "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November",
        "December",
    ]
    func parts(_ date: String?) -> (month: Int, day: Int) {
        let numbers = (date ?? "").split(separator: "-").compactMap { Int($0) }
        return numbers.count == 3 ? (numbers[1], numbers[2]) : (1, 1)
    }
    let (first, last) = (parts(days.first), parts(days.last))
    let end = first.month == last.month ? "\(last.day)" : "\(months[last.month - 1]) \(last.day)"
    return "\(months[first.month - 1]) \(first.day) to \(end)"
}

/// Sends last week's summary to whoever connected our bot, once, on Monday between 7:00 and 22:00 where they are.
struct SummaryMessages: Sendable {
    var diary: DatabaseDiary
    /// Nil when nothing in the week is counted. Then no message comes by itself.
    var text: @Sendable (Week) -> String?
    var send: @Sendable (String, Int64) async throws -> Void
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// In minutes after midnight.
    static let hours = 7 * 60..<22 * 60

    func sendLastWeek(to person: DatabaseDiary.Person) async throws {
        let now = now()
        guard isTime(now, in: person.timeZone), let week = try await diary.lastWeek(of: person, at: now),
            let text = text(week), let chat = try await claim(week.days[0].date, of: person.id, at: now)
        else { return }
        do {
            try await send(text, chat)
            diary.logger.info("Sent a summary")
        } catch {
            // Only then we know that it didn't arrive, and that it can arrive later. Two would be worse than none,
            // because /week brings it at any time.
            if case TelegramProblem.refused(let status) = error, status == 429 || status >= 500 {
                try await giveBack(week.days[0].date, of: person.id, at: now)
            }
            diary.logger.warning(
                "Could not send a summary", metadata: ["why": "\(TelegramProblem.reason(for: error))"])
        }
    }

    private func isTime(_ now: Date, in timeZone: TimeZone) -> Bool {
        let today = day(of: now, in: timeZone)
        guard daysOfWeek(with: today)?.first == today, let midnight = moment(on: today, at: 0, in: timeZone)
        else { return false }
        return Self.hours.contains(Int(now.timeIntervalSince(midnight) / 60))
    }

    /// The number of their chat, for one server only. Nil without a chat, when the message was sent already, and in
    /// a hard time: while badges are stopped, and for a day after something serious.
    private func claim(_ monday: String, of person: UUID, at now: Date) async throws -> Int64? {
        let hard: [EntryReading.Safety] = [.emergency, .notWantingToLive, .restricting]
        let oneDay: Double = 24 * 60 * 60
        return try await diary.postgres.query(
            """
            INSERT INTO weekly_summaries AS theirs (user_id, monday, sent_at)
            SELECT user_id, \(monday)::date, \(now)::timestamptz
            FROM telegram_links JOIN users ON users.id = user_id
            WHERE user_id = \(person) AND chat IS NOT NULL AND badges_stopped_at IS NULL AND NOT EXISTS (
              SELECT FROM entries
              WHERE entries.user_id = \(person) AND written_at > \(now.addingTimeInterval(-oneDay))
                AND safety = ANY (\(hard.map(\.rawValue)))
            )
            ON CONFLICT (user_id, monday) DO UPDATE SET sent_at = excluded.sent_at WHERE theirs.sent_at IS NULL
            RETURNING (SELECT chat FROM telegram_links WHERE telegram_links.user_id = theirs.user_id)
            """,
            logger: diary.logger
        ).collect().first?.decode(Int64?.self) ?? nil
    }

    private func giveBack(_ monday: String, of person: UUID, at now: Date) async throws {
        try await diary.postgres.query(
            """
            UPDATE weekly_summaries SET sent_at = NULL
            WHERE user_id = \(person) AND monday = \(monday)::date AND sent_at = \(now)
            """,
            logger: diary.logger
        )
    }
}
