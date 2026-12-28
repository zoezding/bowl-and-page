import EntryReader
import Foundation
import Logging

/// What happens with last week once it is over: Claude words it, our bot sends it to whoever connected a chat, and an
/// email says that it is ready to whoever wants one. All three are optional. When this looks, and when it tries again,
/// is in `architecture/jobs.md`.
struct MondayMorning: Sendable {
    var diary: DatabaseDiary
    var writer: WeekWriter?
    var messages: SummaryMessages?
    var emails: MondayEmails?
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// One person after the other, so the message has Claude's words when there are any. When Claude doesn't answer,
    /// nobody waits for it, and the message has our own.
    func lookAtLastWeek() async {
        do {
            // Far enough for a week that ended up to a week ago.
            let fifteenDays: Double = 15 * 24 * 60 * 60
            let people = try await diary.whoWrote(since: now().addingTimeInterval(-fifteenDays))
            var writer = writer
            for person in people where !Task.isCancelled {
                do {
                    try await writer?.writeLastWeek(of: person)
                } catch where !Task.isCancelled {
                    // An error reaches Zoe. Without Claude for a while, people have our own sentences.
                    let isOurs = (error as? ReadingError)?.isOursToFix ?? false
                    diary.logger.log(
                        level: isOurs ? .error : .warning, "Could not let Claude word a week",
                        metadata: ["why": "\(nameForLog(error))"])
                    // The others wait for the next time.
                    writer = nil
                }
                try await messages?.sendLastWeek(to: person)
                try await emails?.sendLastWeek(to: person)
            }
        } catch where !Task.isCancelled {
            diary.logger.error("Could not look at last week", metadata: ["why": "\(nameForLog(error))"])
        } catch {}
    }
}
