import Foundation
import Logging
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// When our bot asks “What did you have for lunch?”, and when it doesn't. The clock is made up, and the time zone is
/// Toronto. These need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct MealtimeQuestionTests {
    private let words: Replies.Telegram

    init() throws {
        words = try Handlers.forTests().replies.telegram
    }

    /// Someone who turned the questions on before breakfast on January 5.
    private func withMing(_ test: (WeekTests.Ming, Phone) async throws -> Void) async throws {
        try await WeekTests().withMing { ming in
            try await ming.connect(7)
            _ = try await ming.diary.askAtMealtimes(true, in: 7, at: WeekTests.Ming.now("2026-01-05", "06:00"))
            try await test(ming, Phone())
        }
    }

    // MARK: When it asks

    @Test
    func halfAnHourAfterTheTimeTheySet() async throws {
        try await withMing { ming, phone in
            for clock in ["06:00", "08:25"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == [])
            for clock in ["08:30", "08:35", "12:29", "12:30", "15:00", "18:30", "18:35", "23:00"] {
                try await ming.look(at: phone, "2026-01-05", clock)
            }
            #expect(
                phone.said == [
                    "7: What did you have for breakfast?", "7: What did you have for lunch?",
                    "7: What did you have for dinner?",
                ])
            #expect(phone.messages.allSatisfy { $0.buttons.map { $0.map(\.text) } == [["I didn’t eat"]] })

            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 9 * 60 + 15, lunch: 13 * 60, dinner: 20 * 60) }
            for clock in ["08:30", "09:40", "09:45"] { try await ming.look(at: phone, "2026-01-06", clock) }
            #expect(phone.said.count == 4)
        }
    }

    @Test
    func neverBeforeTheyTurnItOn() async throws {
        try await WeekTests().withMing { ming in
            let phone = Phone()
            try await ming.connect(7)
            #expect(try await ming.change() == BotQuestions(areOn: false, meals: [.breakfast, .lunch, .dinner]))
            try await ming.look(at: phone, "2026-01-05", "12:30")
            // At 12:45 it's too late for lunch.
            _ = try await ming.diary.askAtMealtimes(true, in: 7, at: WeekTests.Ming.now("2026-01-05", "12:45"))
            try await ming.look(at: phone, "2026-01-05", "12:50")
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-05", "18:30")
            #expect(phone.said.count == 1)

            _ = try await ming.diary.askAtMealtimes(false, in: 7, at: WeekTests.Ming.now("2026-01-05", "20:00"))
            try await ming.look(at: phone, "2026-01-06", "08:30")
            #expect(phone.said.count == 1)
        }
    }

    /// Neither a second yes in the chat nor a change in Settings moves the start.
    @Test
    func turningThemOnTwiceChangesNothing() async throws {
        try await withMing { ming, phone in
            _ = try await ming.diary.askAtMealtimes(true, in: 7, at: WeekTests.Ming.now("2026-01-05", "12:32"))
            try await ming.look(at: phone, "2026-01-05", "12:33")
            #expect(phone.said.count == 1)
            try await ming.change(at: "18:32") { $0.questions = BotQuestions(areOn: true) }
            try await ming.look(at: phone, "2026-01-05", "18:33")
            #expect(phone.said.count == 2)
        }
    }

    @Test
    func aMealTheyTurnedOffIsLeftOut() async throws {
        try await withMing { ming, phone in
            try await ming.change { $0.questions = BotQuestions(areOn: true, meals: [.lunch, .dinner]) }
            for clock in ["08:30", "12:30", "18:30"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == ["7: What did you have for lunch?", "7: What did you have for dinner?"])
        }
    }

    /// The server was down, for example.
    @Test
    func afterAnHourTheMealIsLeftOut() async throws {
        try await withMing { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "09:30")
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-05", "13:29")
            #expect(phone.said.count == 1)
        }
    }

    @Test
    func aLateDinnerIsAskedAboutAfterMidnight() async throws {
        try await withMing { ming, phone in
            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 9 * 60, lunch: 14 * 60, dinner: 23 * 60 + 45) }
            try await ming.write("tea", "2026-01-05", "14:20")
            for clock in ["00:10", "00:15", "00:20"] { try await ming.look(at: phone, "2026-01-06", clock) }
            #expect(phone.said == ["7: What did you have for dinner?"])

            try await ming.text("rice", "2026-01-06", "00:21")
            #expect(try await ming.entries("2026-01-05") == ["14:20 tea", "23:45 rice"])
            #expect(try await ming.entries("2026-01-06") == [])

            // An answer without a food is about the evening before, too.
            try await ming.look(at: phone, "2026-01-07", "00:15")
            try await ming.text("just some water", "2026-01-07", "00:20")
            #expect(try await ming.entries("2026-01-06") == ["23:45 just some water"])
        }
    }

    // MARK: When it doesn't

    /// Two hours before the mealtime is the earliest that counts, on the page or in the chat.
    @Test
    func notWhenTheyWroteAlready() async throws {
        try await withMing { ming, phone in
            try await ming.write("tea", "2026-01-05", "09:59")
            try await ming.look(at: phone, "2026-01-05", "12:30")
            #expect(phone.said.count == 1)
            try await ming.text("soup with beans", "2026-01-06", "10:00")
            try await ming.look(at: phone, "2026-01-06", "12:30")
            try await ming.write("tea", "2026-01-06", "18:29")
            try await ming.look(at: phone, "2026-01-06", "18:30")
            #expect(phone.said.count == 1)
        }
    }

    /// Nobody knows yet whether there is something serious in it.
    @Test
    func notWhileAnEntryWaits() async throws {
        try await withMing { ming, phone in
            let entry = try await ming.write("tea", "2026-01-05", "07:30", isSorted: false)
            for clock in ["12:30", "12:40"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == [])
            try await ming.sort(entry, "2026-01-05", "12:41")
            try await ming.look(at: phone, "2026-01-05", "12:45")
            #expect(phone.said.count == 1)
        }
    }

    @Test(arguments: ["emergency", "not_wanting_to_live", "restricting"])
    func notForADayAfterSomethingSerious(safety: String) async throws {
        try await withMing { ming, phone in
            let entry = try await ming.write("tea", "2026-01-05", "09:00")
            try await ming.diary.postgres.query(
                "UPDATE entries SET safety = \(safety) WHERE id = \(entry)", logger: ming.diary.logger)
            for (date, clock) in [("2026-01-05", "12:30"), ("2026-01-05", "18:30"), ("2026-01-06", "08:59")] {
                try await ming.look(at: phone, date, clock)
            }
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-06", "09:01")
            #expect(phone.said.count == 1)
        }
    }

    @Test
    func notWhileBadgesAreStopped() async throws {
        try await withMing { ming, phone in
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: ming.diary.logger)
            for date in ["2026-01-05", "2026-01-09"] { try await ming.look(at: phone, date, "12:30") }
            #expect(phone.said == [])
            // Nor can they turn them on in the chat then.
            let asked = try await ming.diary.askAtMealtimes(true, in: 7, at: .now)
            #expect(asked == AskedInChat(areBadgesStopped: true))
            // The days in between don't count as days without an answer.
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: ming.diary.logger)
            try await ming.look(at: phone, "2026-01-09", "18:30")
            #expect(phone.said == ["7: What did you have for dinner?"])
        }
    }

    // MARK: Three days without a word

    @Test
    func thenItStopsAndSaysHowToGoOn() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06", "2026-01-07"] {
                for clock in ["08:30", "12:30", "18:30"] { try await ming.look(at: phone, date, clock) }
            }
            #expect(phone.said.count == 9)
            for (date, clock) in [("2026-01-08", "08:30"), ("2026-01-08", "08:35"), ("2026-01-08", "12:30"), ("2026-01-09", "08:30")] {
                try await ming.look(at: phone, date, clock)
            }
            #expect(phone.said.count == 10 && phone.said.last == "7: \(words.wentQuiet)")
            #expect(phone.messages.last?.buttons == [[.init(text: "Ask me again", callback_data: "ask")]])
            #expect(try await ming.change()?.areOn == false)

            // The last message asked nothing, so what they write now is an entry like any other.
            try await ming.text("rice", "2026-01-08", "09:00")
            #expect(try await ming.entries("2026-01-08") == ["9:00 rice"])
        }
    }

    /// Also for someone who hasn't written since.
    @Test
    func askMeAgainStartsThreeNewDays() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06", "2026-01-07", "2026-01-08"] {
                try await ming.look(at: phone, date, "08:30")
            }
            #expect(phone.said.count == 4 && phone.said.last == "7: \(words.wentQuiet)")
            _ = try await ming.diary.askAtMealtimes(true, in: 7, at: WeekTests.Ming.now("2026-01-08", "09:00"))
            for date in ["2026-01-08", "2026-01-09", "2026-01-10"] { try await ming.look(at: phone, date, "12:30") }
            #expect(phone.said.suffix(3) == Array(repeating: "7: What did you have for lunch?", count: 3))
            try await ming.look(at: phone, "2026-01-11", "12:30")
            #expect(phone.said.count == 8 && phone.said.last == "7: \(words.wentQuiet)")
        }
    }

    /// Whatever they write, and wherever.
    @Test
    func aWordInBetweenStartsTheDaysAnew() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06", "2026-01-07"] { try await ming.look(at: phone, date, "12:30") }
            try await ming.write("tea", "2026-01-07", "22:00")
            for date in ["2026-01-08", "2026-01-09", "2026-01-10"] { try await ming.look(at: phone, date, "12:30") }
            #expect(phone.said == Array(repeating: "7: What did you have for lunch?", count: 6))
            try await ming.look(at: phone, "2026-01-11", "12:30")
            #expect(phone.said.last == "7: \(words.wentQuiet)")
        }
    }

    // MARK: Once

    @Test
    func onlyOneOfTwoServersAsks() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06", "2026-01-07"] {
                _ = try await together(4) { _ in try await ming.look(at: phone, date, "12:30") }
            }
            #expect(phone.said.count == 3)
            _ = try await together(4) { _ in try await ming.look(at: phone, "2026-01-08", "12:30") }
            #expect(phone.said.count == 4 && phone.said.last == "7: \(words.wentQuiet)")
        }
    }

    /// Then it surely didn't arrive, and the next try comes after five minutes.
    @Test(arguments: [429, 500, 502])
    func aBusyTelegramGetsItAgain(status: Int) async throws {
        try await withMing { ming, phone in
            phone.fail(TelegramProblem.refused(status: status))
            for clock in ["12:30", "12:35"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.tries == 2 && phone.said == [])
            phone.recover()
            for clock in ["12:40", "12:45"] { try await ming.look(at: phone, "2026-01-05", clock) }
            for date in ["2026-01-06", "2026-01-07"] { try await ming.look(at: phone, date, "12:30") }
            #expect(phone.said.count == 3)

            phone.fail(TelegramProblem.refused(status: status))
            try await ming.look(at: phone, "2026-01-08", "12:30")
            #expect(try await ming.change()?.areOn == true)
            phone.recover()
            for clock in ["12:35", "12:40"] { try await ming.look(at: phone, "2026-01-08", clock) }
            #expect(phone.said.count == 4 && phone.said.last == "7: \(words.wentQuiet)")
        }
    }

    /// They blocked the bot, or nobody knows whether it arrived.
    @Test(arguments: [TelegramProblem.refused(status: 403), nil])
    func otherwiseItIsNotAskedAgain(problem: TelegramProblem?) async throws {
        struct TookTooLong: Error {}
        try await withMing { ming, phone in
            phone.fail(problem ?? TookTooLong())
            try await ming.look(at: phone, "2026-01-05", "12:30")
            phone.recover()
            try await ming.look(at: phone, "2026-01-05", "12:35")
            #expect(phone.tries == 1 && phone.said == [])
        }
    }

    // MARK: What they answer

    /// The first thing they write in the chat, in the next two hours.
    @Test
    func anAnswerStandsAtTheTimeOfTheMeal() async throws {
        try await withMing { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            #expect(try await ming.text("rice", "2026-01-05", "13:10") == "Lunch: rice")
            #expect(try await ming.text("tea", "2026-01-05", "13:20") == "tea")
            #expect(try await ming.entries("2026-01-05") == ["12:00 rice", "13:20 tea"])

            // Their own time counts more.
            try await ming.look(at: phone, "2026-01-06", "18:30")
            #expect(try await ming.text("beans at noon", "2026-01-06", "19:00") == "Dinner: beans at noon")
            // Without a food, there is only the time of the question.
            try await ming.look(at: phone, "2026-01-07", "18:30")
            try await ming.text("just some water", "2026-01-07", "20:30")
            #expect(try await ming.entries("2026-01-06") == ["12:00 beans at noon"])
            #expect(try await ming.entries("2026-01-07") == ["18:00 just some water"])

            try await ming.look(at: phone, "2026-01-08", "18:30")
            #expect(try await ming.text("rice", "2026-01-08", "20:31") == "rice")
            #expect(phone.said.count == 4)
        }
    }

    /// They changed the time after the question.
    @Test
    func anAnswerIsNeverInTheFuture() async throws {
        try await withMing { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 8 * 60, lunch: 14 * 60, dinner: 18 * 60) }
            try await ming.text("rice", "2026-01-05", "12:50")
            #expect(try await ming.entries("2026-01-05") == ["12:50 rice"])
        }
    }

    @Test
    func aReplyIsAboutTheMessageItBelongsTo() async throws {
        try await withMing { ming, phone in
            for clock in ["08:30", "12:30"] { try await ming.look(at: phone, "2026-01-05", clock) }
            // The first question, at any time.
            #expect(try await ming.text("oatmeal", "2026-01-05", "17:00", repliesTo: 1) == "Breakfast: oatmeal")
            #expect(try await ming.entries("2026-01-05") == ["8:00 oatmeal"])

            try await ming.look(at: phone, "2026-01-05", "18:30")
            #expect(phone.said.count == 2, "They wrote at 17:00")
            try await ming.look(at: phone, "2026-01-06", "08:30")
            #expect(try await ming.text("rice", "2026-01-06", "08:40", repliesTo: 77) == "rice")
        }
    }

    /// On the website, nobody sees the question.
    @Test
    func anEntryOnThePageIsNoAnswerAndNothingAfterItIs() async throws {
        try await withMing { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.write("butter", "2026-01-05", "12:50")
            #expect(try await ming.text("rice", "2026-01-05", "12:55") == "rice")
            #expect(try await ming.entries("2026-01-05") == ["12:50 butter", "12:55 rice"])
        }
    }

    @Test
    func aTimeTheyChooseCountsMore() async throws {
        try await withMing { ming, phone in
            func hasFixedIt() async throws -> Bool {
                try await !ming.diary.postgres.query(
                    "SELECT 1 FROM user_badges WHERE badge = 'fixed-it'", logger: ming.diary.logger
                ).collect().isEmpty
            }
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.text("rice", "2026-01-05", "12:40")
            #expect(try await !hasFixedIt())
            let now = try WeekTests.Ming.now("2026-01-05", "14:00")
            let entry = try #require(
                try await ming.diary.oneDay("2026-01-05", in: ming.browser, at: now)?.days.first?.entries.first?.id)
            let change = EntryChange(time: .init(day: "2026-01-05", minutes: 11 * 60 + 15))
            #expect(try await ming.diary.edit(entry, making: change, in: ming.browser, at: now) == true)
            #expect(try await ming.entries("2026-01-05") == ["11:15 rice"])
            #expect(try await hasFixedIt())
            // It stays when they change the words, and the sorter reads them again.
            let words = EntryChange(words: "rice and beans")
            #expect(try await ming.diary.edit(entry, making: words, in: ming.browser, at: now) == false)
            try await ming.sort(entry, "2026-01-05", "14:01")
            #expect(try await ming.entries("2026-01-05") == ["11:15 rice and beans"])
        }
    }

    // MARK: Leaving

    @Test
    func afterDisconnectingEverythingAboutThemIsGone() async throws {
        try await withMing { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.text("rice", "2026-01-05", "12:40")
            #expect(try await ming.diary.disconnect(7))
            try await ming.look(at: phone, "2026-01-05", "18:30")
            #expect(phone.said.count == 1)
            #expect(try await ming.change() == nil)
            #expect(try await ming.entries("2026-01-05") == ["12:00 rice"])

            // Whoever connects again starts without questions.
            try await ming.connect(7)
            try await ming.look(at: phone, "2026-01-06", "12:30")
            #expect(phone.said.count == 1)
            #expect(try await ming.change()?.areOn == false)
            #expect(try await ming.text("tea", "2026-01-06", "12:40", repliesTo: 1) == "tea")
        }
    }
}

/// Where the bot's messages arrive. The first has the number 1.
private final class Phone: Sendable {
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
    fileprivate func look(at phone: Phone, _ date: String, _ clock: String) async throws {
        let now = try Self.now(date, clock)
        await MealtimeQuestions(
            diary: diary, words: try Handlers.forTests().replies.telegram, send: { try phone.receive($0, in: $1) },
            now: { now }
        ).askWhoIsDue()
    }

    /// Changes something in Settings, on January 5.
    ///
    /// - Returns: what stands there about the questions. Nil without a chat.
    @discardableResult
    fileprivate func change(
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
    fileprivate func text(
        _ words: String, _ date: String, _ clock: String, repliesTo: Int64? = nil
    ) async throws -> String? {
        let entry = ChatEntry(words: words, chat: 7, key: "\(date) \(clock)", message: 100, repliesTo: repliesTo)
        guard case .new(let id, false) = try await diary.save(entry, at: Self.now(date, clock)) else { return nil }
        return try await sort(id, date, clock)
    }

    /// - Returns: what Claude gets to read.
    @discardableResult
    fileprivate func sort(_ entry: UUID, _ date: String, _ clock: String) async throws -> String? {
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
    fileprivate func entries(_ date: String) async throws -> [String] {
        let day = try await diary.oneDay(date, in: browser, at: Self.now("2026-01-16", "12:00"))?.days.first
        return day?.entries.map { "\($0.time) \($0.words)" } ?? []
    }
}
