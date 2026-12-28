import Foundation
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// Where the bot's messages arrive. The first has the number 1.
final class Phone: Sendable {
    private struct State {
        var said: [String] = []
        var messages: [BotMessage] = []
        var tries = 0
        var problem: (any Error)?
    }
    private let state = Mutex(State())

    /// Each with the number of the chat in front.
    var said: [String] { state.withLock { $0.said } }
    var messages: [BotMessage] { state.withLock { $0.messages } }
    var tries: Int { state.withLock { $0.tries } }

    func fail(_ problem: any Error) { state.withLock { $0.problem = problem } }
    func recover() { state.withLock { $0.problem = nil } }

    func receive(_ message: BotMessage, in chat: Int64) throws -> Int64 {
        try state.withLock { state in
            state.tries += 1
            if let problem = state.problem { throw problem }
            state.said.append("\(chat): \(message.text)")
            state.messages.append(message)
            return Int64(state.said.count)
        }
    }
}

extension WeekTests.Ming {
    /// Runs the job once.
    func look(at phone: Phone, _ date: String, _ clock: String) async throws {
        let now = try Self.now(date, clock)
        await BotPrompts(
            diary: diary, words: try Handlers.forTests().replies.telegram, send: { try phone.receive($0, in: $1) },
            now: { now }
        ).askWhoIsDue()
    }

    /// Says yes to one kind of questions in the chat, or to both.
    @discardableResult
    func turnOn(
        atMealtimes: Bool = false, afterMeals: Bool = false, _ date: String, _ clock: String
    ) async throws -> AskedInChat? {
        try await diary.turnOnQuestions(
            atMealtimes: atMealtimes, afterMeals: afterMeals, in: 7, at: Self.now(date, clock))
    }

    /// Changes something in Settings, on January 5.
    ///
    /// - Returns: what stands there about the questions. Nil without a chat.
    @discardableResult
    func change(
        at clock: String = "07:00", _ change: (inout SettingsChange) -> Void = { _ in }
    ) async throws -> BotQuestions? {
        var changes = SettingsChange()
        change(&changes)
        let settings = try #require(
            try await diary.settings(in: browser, changing: changes, at: Self.now("2026-01-05", clock)))
        return settings.isTelegramConnected ? settings.questions : nil
    }

    /// Writes in the chat, and lets the sorter read it.
    ///
    /// - Returns: what Claude gets to read.
    @discardableResult
    func text(
        _ words: String, _ date: String, _ clock: String, repliesTo: Int64? = nil
    ) async throws -> String? {
        let entry = ChatEntry(words: words, chat: 7, key: "\(date) \(clock)", message: 100, repliesTo: repliesTo)
        guard case .new(let id, false) = try await diary.save(entry, at: Self.now(date, clock)) else { return nil }
        return try await sort(id, date, clock)
    }

    /// - Returns: what Claude gets to read.
    @discardableResult
    func sort(_ entry: UUID, _ date: String, _ clock: String) async throws -> String? {
        let now = try Self.now(date, clock), asked = Mutex<String?>(nil)
        let reader = StandIn { words in
            asked.withLock { $0 = words }
            return try await WeekTests.reader.read(words) { _ in }
        }
        let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, now: { now })
        #expect(await sorter.processEntry(entry) == .saved)
        return asked.withLock { $0 }
    }

    /// Of one day, each with its time.
    func entries(_ date: String) async throws -> [String] {
        let day = try await diary.oneDay(date, in: browser, at: Self.now("2026-01-16", "12:00"))?.days.first
        return day?.entries.map { "\($0.time) \($0.words)" } ?? []
    }
}
