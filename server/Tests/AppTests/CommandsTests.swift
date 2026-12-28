import Foundation
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// `/today`, `/badges` and `/undo` in our bot. `/week` is in `SummaryMessageTests`. Most of these need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct CommandsTests {
    private let words: Replies.Telegram
    /// "eggs at 0:01" is about today at 0:01.
    private let reader = StandIn { sent in
        var reading = EntryReading.nothing
        let time = EntryReading.Time(
            day: sent.contains("yesterday") ? .yesterday : .notSaid, clock: sent.contains("at 0:01") ? "0:01" : "",
            half: .notSaid, part: .notSaid)
        reading.meals = [.init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: "eggs", food: "egg")])]
        return reading
    }

    init() throws {
        words = try Handlers.forTests().replies.telegram
    }

    @Test
    func aCommandCanHaveTheNameOfTheBot() {
        #expect(ToTheBot("/today") == .today && ToTheBot(" /Badges@bowl_test_bot ") == .badges)
        #expect(ToTheBot("/undo the last one") == .undo && ToTheBot("/undone") == .anotherCommand)
        #expect(ToTheBot("undo") == .words)
    }

    // MARK: /today

    @Test
    func todayHasTheEntriesOfThePage() async throws {
        try await withBot(reader: reader) { bot in
            #expect(try await bot.answer(to: "/today") == "Nothing written today yet.")
            for text in ["eggs", "eggs yesterday", "eggs at 0:01"] { try await bot.hears(text) }
            try await bot.writeOnThePage("tea")

            let day = try #require(try await bot.diary.days(in: bot.browser, at: .now)?.days.first)
            #expect(day.entries.map(\.words) == ["eggs at 0:01", "eggs", "tea"])
            let list = day.entries.map { "\($0.time) \($0.words)" }.joined(separator: "\n")
            #expect(
                try await bot.answer(to: "/today") == """
                    \(weekdayAndDate(day.date))

                    \(list)

                    The whole day: https://bowlandpage.test/today
                    """)
            #expect(list.hasPrefix("0:01 eggs at 0:01\n"))
        }
    }

    /// Telegram takes 4096 characters, and an entry can have 500.
    @Test
    func aLongDayHasOnlyTheLatest() async throws {
        try await withBot { bot in
            for number in 10...20 { try await bot.hears("\(number) " + String(repeating: "x", count: 497)) }
            let said = try #require(try await bot.answer(to: "/today"))
            #expect(said.utf16.count <= 4096 && said.contains("\nThe last 7 of 11:\n\n"))
            for number in 10...20 { #expect(said.contains(" \(number) xx") == (number > 13)) }
        }
    }

    // MARK: /badges

    @Test
    func badgesLinksToTheCoverUnlessTheyArePaused() async throws {
        try await withBot { bot in
            #expect(
                try await bot.answer(to: "/badges")
                    == "Your badges are on the cover of the Food Almanac:\nhttps://bowlandpage.test/almanac")
            try await bot.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: bot.diary.logger)
            #expect(try await bot.answer(to: "/badges") == words.paused)
        }
    }

    // MARK: /undo

    @Test
    func undoTakesBackTheLastEntryOfToday() async throws {
        try await withBot(reader: reader) { bot in
            for text in ["noodles", "eggs", "soup"] { try await bot.hears(text) }
            try await bot.writeOnThePage("tea")
            // The last one is the one they wrote last, whatever time it is about.
            try await bot.hears("toast at 0:01")
            #expect(try await bot.answer(to: "/undo") == "Taken back: “toast at 0:01”.")
            #expect(try await bot.answer(to: "/undo") == "Taken back: “tea”.")
            // By now it has other words.
            let soup = try #require(try await bot.entriesOfToday().last)
            _ = try await bot.diary.edit(soup.id, making: .init(words: "hot soup"), in: bot.browser, at: .now)
            #expect(try await bot.answer(to: "/undo") == "Taken back: “hot soup”.")
            #expect(try await bot.entriesOfToday().map(\.words) == ["noodles", "eggs"])
            #expect(try await bot.count("meals") == 2)

            // Yesterday's don't go that quickly.
            try await bot.diary.postgres.query(
                "UPDATE entries SET day = day - 1 WHERE words = 'noodles'", logger: bot.diary.logger)
            #expect(try await bot.answer(to: "/undo") == "Taken back: “eggs”.")
            for _ in 1...2 { #expect(try await bot.answer(to: "/undo") == words.nothingToUndo) }
            #expect(try await bot.count("entries") == 1)
        }
    }

    /// Telegram does that when our answer got lost. The entry before it has to stay.
    @Test
    func theSameMessageTwiceTakesBackOne() async throws {
        try await withBot(reader: reader) { bot in
            for text in ["noodles", "soup", "eggs"] { try await bot.hears(text) }
            let undo = bot.message("/undo"), handlers = bot.handlers
            let said = try await together(4) { _ in try await handlers.botAnswer(to: undo).call?.text }
            #expect(said.compactMap(\.self).sorted() == Array(repeating: "Taken back.", count: 3) + ["Taken back: “eggs”."])
            #expect(try await bot.entriesOfToday().map(\.words) == ["noodles", "soup"])

            #expect(try await bot.answer(to: "/undo") == "Taken back: “soup”.")
            // One from before comes late.
            #expect(try await handlers.botAnswer(to: undo).call?.text == "Taken back.")
            #expect(try await bot.entriesOfToday().map(\.words) == ["noodles"])
        }
    }

    /// Then “Still sorting it out.” would be wrong.
    @Test
    func theBotSaysNothingAboutWhatIsTakenBack() async throws {
        let (claude, slowAnswer) = AsyncStream.makeStream(of: Void.self)
        let isReading = Mutex(false)
        let reader = StandIn { _ in
            isReading.withLock { $0 = true }
            for await _ in claude {}
            return .nothing
        }
        try await withBot(reader: reader, patience: .seconds(1)) { bot in
            async let isSaid: Void = bot.hears("Two eggs")
            try await wait { isReading.withLock { $0 } }
            #expect(try await bot.answer(to: "/undo") == "Taken back: “Two eggs”.")
            try await isSaid
            slowAnswer.finish()
            try await bot.handlers.answerWhatIsDue(at: .now + 60)
            #expect(bot.telegram.said.isEmpty)
            #expect(try await bot.count("entries") == 0)
        }
    }
}

extension BotInChat {
    fileprivate func writeOnThePage(_ words: String) async throws {
        let writing = Writing(words: words, browser: browser)
        _ = try await diary.save(writing, at: .now)
        _ = await handlers.sortEntry(writing.id) { false }
    }

    fileprivate func entriesOfToday() async throws -> [Entry] {
        try await diary.days(in: browser, at: .now)?.days.first?.entries ?? []
    }

    fileprivate func count(_ table: String) async throws -> Int {
        try await diary.postgres.query("SELECT 1 FROM \(unescaped: table)", logger: diary.logger).collect().count
    }
}
