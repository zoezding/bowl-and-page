import Foundation
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// Which texts of Claude a week can have.
extension WeekFactsTests {
    /// The second example in what we tell Claude. The first one is the week in the pictures.
    private var riceEveryDay: Week {
        week(
            [meal("8:00", "congee", "rice", "egg")], [meal("12:00", "curry", "rice", "lentils")],
            [meal("12:00", "rice bowl", "rice", "tofu", "spinach")],
            [meal("12:00", "leftover curry", "rice", "beans")], [meal("18:00", "fried rice", "rice")])
    }

    /// The lists are what the server would send, and the texts are ones it keeps.
    @Test
    func theExamplesForClaudeHoldUp() throws {
        #expect(SummaryExample.all.count == 2)
        for (example, week) in zip(SummaryExample.all, [mine, riceEveryDay]) {
            let facts = try #require(WeekFacts(week, questions: questions))
            #expect(sentences.list(facts) == example.facts)
            let pieces = try sentences.pieces(of: example.text, from: facts)
            #expect(pieces.map(\.words).joined() == example.text)
            // Each of these can be tapped, like in our own sentences.
            #expect(pieces.compactMap(\.about) == (facts.foods + facts.groups).map(\.id))
        }
    }

    @Test
    func anEntryThatIsNotQuotedIsNotInTheList() throws {
        var week = mine
        week.days[2].entries[1].canBeQuoted = false
        let list = sentences.list(try #require(WeekFacts(week, questions: questions)))
        #expect(list.contains("- Eggs: four days (Monday’s rice with egg and spinach; Thursday’s beef noodle soup; "))
        #expect(!list.contains("steak"))
    }

    /// The text of the first example, with one thing in it that isn't so.
    @Test(arguments: [
        ("four days", "five days", SummaryProblem.wrongNumber),
        ("four days", "4 days", .wrongNumber),
        ("four days", "four days, three", .wrongNumber),
        ("leafy greens on three", "leafy greens", .wrongNumber),
        ("grain foods on five", "grain foods on six", .wrongNumber),
        ("Eggs found", "Four days: eggs found", .wrongNumber),
        ("steak and eggs", "pancakes", .wrongWord),
        ("Wednesday’s", "Friday’s", .wrongWord),
        // It is theirs, but had no eggs in it.
        ("Wednesday’s steak and eggs", "Tuesday’s greens and tofu", .wrongWord),
        ("leafy greens", "spinach", .wrongWord),
        ("on four days", "on only four days", .wrongWord),
        ("on four days", "on four whole days", .wrongWord),
        ("Eggs found", "Eggs and more eggs found", .wrongWord),
        ("on three.", "on three!", .wrongWord),
        ("on three.", "on three (well done).", .wrongWord),
        (", vegetables and fruits on three", "", .incomplete),
        ("Eggs found", "eggs found", .wrongShape),
        ("fruits on three.", "fruits on three", .wrongShape),
        ("Protein", "\(String(repeating: "There it is. ", count: 20))Protein", .wrongShape),
    ])
    func whatDoesNotHoldUp(right: String, wrong: String, problem: SummaryProblem) throws {
        let facts = try #require(WeekFacts(mine, questions: questions))
        let text = SummaryExample.all[0].text.replacing(right, with: wrong, maxReplacements: 1)
        #expect(text != SummaryExample.all[0].text)
        #expect(throws: problem) { try sentences.pieces(of: text, from: facts) }
    }

    @Test
    func eitherKindOfApostrophe() throws {
        let facts = try #require(WeekFacts(mine, questions: questions))
        let text = SummaryExample.all[0].text
        let pieces = try sentences.pieces(of: text.replacing("’", with: "'"), from: facts)
        #expect(pieces.map(\.words).joined() == text)
    }

    /// With two days, nothing is counted, so there is nothing to word.
    @Test
    func aWeekWithoutCountsHasNoText() throws {
        let toast = [meal("8:00", "toast", "bread")]
        let facts = try #require(WeekFacts(week(toast, toast), questions: questions))
        #expect(sentences.list(facts) == "")
        #expect(throws: SummaryProblem.wrongShape) { try sentences.pieces(of: "This was the week.", from: facts) }
    }
}

/// The job on Monday morning. These need a real PostgreSQL.
extension WeekTests {
    private static let ours = "Beans and lentils turned up on three days. Protein foods were there on three."
    private static let claudes = """
        Beans and lentils turned up on three days, as in Monday’s bean soup. Protein foods were there on three.
        """

    @Test
    func claudeWordsTheWeekOnMondayMorning() async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            let claude = StandInClaude { _ in Self.claudes }
            try await ming.look(for: claude, "2026-01-11", "23:00")
            try await ming.look(for: claude, "2026-01-12", "06:59")
            #expect(claude.asked.isEmpty)
            #expect(try await ming.reads("2026-01-12", "06:59") == Self.ours)

            try await ming.look(for: claude, "2026-01-12", "07:00")
            #expect(
                claude.asked == [
                    """
                    Foods
                    - Beans and lentils: three days (Monday’s bean soup; Wednesday’s beans; Friday’s bean soup)
                    Food groups
                    - Protein foods: three days
                    """
                ])
            #expect(try await ming.reads("2026-01-12", "07:01") == Self.claudes)

            // It is there now, also once it is an earlier week.
            try await ming.look(for: claude, "2026-01-12", "09:00")
            try await ming.look(for: claude, "2026-01-19", "09:00")
            #expect(claude.asked.count == 1)
            #expect(try await ming.reads("2026-01-20", "12:00", week: "2026-01-05") == Self.claudes)
            let cost = try await ming.lines("SELECT calls || ' ' || microdollars FROM usage WHERE day = '2026-01-12'")
            #expect(cost == ["1 11000"])
        }
    }

    /// A wrong number, a wrong quote, and half an answer.
    @Test(arguments: [("three days", "four days"), ("Monday’s bean soup", "Monday’s pancakes"), ("Beans", "")])
    func aWrongTextIsThrownAway(right: String, wrong: String) async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            let claude = StandInClaude { _ in
                guard !wrong.isEmpty else { throw ReadingError.stoppedEarly(reason: "max_tokens") }
                return Self.claudes.replacing(right, with: wrong)
            }
            // Once an hour, and three times at most.
            for (clock, asked) in [("07:00", 1), ("07:10", 1), ("08:00", 2), ("09:00", 3), ("10:00", 3), ("20:00", 3)] {
                try await ming.look(for: claude, "2026-01-12", clock)
                #expect(claude.asked.count == asked, "\(clock)")
                #expect(try await ming.reads("2026-01-12", clock) == Self.ours)
            }
            #expect(try await ming.lines("SELECT coalesce(words, 'none') FROM weekly_summaries") == ["none"])
        }
    }

    @Test
    func undoingAnEntryMakesTheTextAgain() async throws {
        try await withMing { ming in
            let entries = try await ming.writeAboutBeans()
            let saturday = try await ming.write("beans at noon", "2026-01-10", "13:00")
            let claude = StandInClaude { facts in
                facts.contains("four days") ? Self.claudes.replacing("three", with: "four") : Self.claudes
            }
            try await ming.look(for: claude, "2026-01-12", "07:00")
            #expect(try await ming.reads("2026-01-12", "07:05") == Self.claudes.replacing("three", with: "four"))

            // The text could quote it, so it goes at once.
            #expect(try await ming.diary.undo(saturday, in: ming.browser, at: Ming.now("2026-01-12", "07:06")))
            #expect(try await ming.lines("SELECT words FROM weekly_summaries WHERE words IS NOT NULL") == [])
            #expect(try await ming.reads("2026-01-12", "07:06") == Self.ours)
            try await ming.look(for: claude, "2026-01-12", "07:10")
            #expect(try await ming.reads("2026-01-12", "07:11") == Self.claudes)

            // The same goes for other words. Nothing is made while they wait to be sorted.
            let change = EntryChange(words: "rice")
            _ = try await ming.diary.edit(entries[0], making: change, in: ming.browser, at: Ming.now("2026-01-12", "07:12"))
            #expect(try await ming.lines("SELECT words FROM weekly_summaries WHERE words IS NOT NULL") == [])
            try await ming.look(for: claude, "2026-01-12", "07:20")
            #expect(claude.asked.count == 2)
        }
    }

    /// Nothing was undone here, but what the text says isn't all of it any more.
    @Test
    func anEntryAboutLastNightMakesItAgain() async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            let claude = StandInClaude { facts in
                Self.claudes + (facts.contains("Grain foods: one day") ? " Grain foods came up on one." : "")
            }
            try await ming.look(for: claude, "2026-01-12", "07:00")
            try await ming.write("rice yesterday", "2026-01-12", "07:30")
            let ours = "Beans and lentils turned up on three days. Protein foods were there on three, grain foods on one."
            #expect(try await ming.reads("2026-01-12", "07:31") == ours)
            try await ming.look(for: claude, "2026-01-12", "08:00")
            #expect(try await ming.reads("2026-01-12", "08:01") == Self.claudes + " Grain foods came up on one.")
        }
    }

    /// That costs nothing, so it doesn't count as one of the three.
    @Test
    func whileClaudeDoesNotAnswerItGoesOnTrying() async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            let isDown = Mutex(true)
            let claude = StandInClaude { _ in
                if isDown.withLock({ $0 }) { throw ReadingError.refusedRequest(status: 529, message: "Overloaded") }
                return Self.claudes
            }
            for clock in ["07:00", "08:00", "09:00", "10:00", "11:00"] {
                try await ming.look(for: claude, "2026-01-12", clock)
            }
            #expect(claude.asked.count == 5)
            #expect(try await ming.reads("2026-01-12", "11:30") == Self.ours)
            isDown.withLock { $0 = false }
            // Also days later.
            try await ming.look(for: claude, "2026-01-18", "23:00")
            #expect(try await ming.reads("2026-01-18", "23:01") == Self.claudes)
        }
    }

    /// The page doesn't mind, because it has our own sentences.
    @Test
    func withoutMoneyClaudeIsNotAsked() async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            try await ming.diary.postgres.query(
                "INSERT INTO usage (day, calls, microdollars) VALUES ('2026-01-02', 1, 5000000)", logger: ming.diary.logger)
            let claude = StandInClaude { _ in Self.claudes }
            try await ming.look(for: claude, "2026-01-12", "07:00")
            #expect(claude.asked.isEmpty)
            #expect(try await ming.reads("2026-01-12", "07:01") == Self.ours)
        }
    }

    @Test
    func onlyOneOfTwoServersAsks() async throws {
        try await withMing { ming in
            try await ming.writeAboutBeans()
            let claude = StandInClaude { _ in
                try await Task.sleep(for: .milliseconds(100))
                return Self.claudes
            }
            _ = try await together(4) { _ in try await ming.look(for: claude, "2026-01-12", "07:00") }
            #expect(claude.asked.count == 1)
            #expect(try await ming.reads("2026-01-12", "07:01") == Self.claudes)
        }
    }

    @Test
    func nothingIsWordedInAHardTime() async throws {
        try await withMing { ming in
            let entries = try await ming.writeAboutBeans()
            let logger = ming.diary.logger
            let claude = StandInClaude { _ in Self.claudes }
            // In the week itself.
            try await ming.diary.postgres.query(
                "UPDATE entries SET safety = 'emergency' WHERE id = \(entries[1])", logger: logger)
            try await ming.look(for: claude, "2026-01-12", "07:00")
            try await ming.diary.postgres.query(
                "UPDATE entries SET safety = 'none' WHERE id = \(entries[1])", logger: logger)
            // On the morning after, which stops the badges.
            try await ming.write("barely ate", "2026-01-12", "07:30")
            try await ming.look(for: claude, "2026-01-12", "08:00")
            #expect(claude.asked.isEmpty)

            // With a text that is there already, too.
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: logger)
            try await ming.look(for: claude, "2026-01-12", "09:00")
            #expect(try await ming.reads("2026-01-12", "09:01") == Self.claudes)
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: logger)
            #expect(try await ming.reads("2026-01-12", "09:02") == nil)
        }
    }

    @Test
    func everyoneGetsTheirOwnText() async throws {
        try await withMing { ming in
            let entries = try await ming.writeAboutBeans()
            let code = InviteCode()
            try await ming.diary.postgres.save(Invite(name: "Lin"), under: code, logger: ming.diary.logger)
            let hello = Writing(words: "Hello", invite: code, tickedIn: .gmt)
            let lin = Ming(
                diary: ming.diary, browser: try newBrowser(await ming.diary.save(hello, at: Ming.now("2026-01-05", "12:00"))))
            for date in ["2026-01-06", "2026-01-07", "2026-01-08"] { try await lin.write("rice at noon", date, "13:00") }
            try await ming.diary.postgres.query("UPDATE entries SET state = 'sorted'", logger: ming.diary.logger)

            // Lin has no account yet.
            let rice = "This week had rice on three days. Grain foods were there on three."
            let claude = StandInClaude { $0.contains("Rice") ? rice : Self.claudes }
            try await ming.look(for: claude, "2026-01-12", "08:00")
            #expect(claude.asked.count == 1)
            try await ming.diary.postgres.query(
                "UPDATE users SET google_id = '1002', expires_at = NULL WHERE google_id IS NULL", logger: ming.diary.logger)
            try await ming.look(for: claude, "2026-01-12", "09:00")
            #expect(claude.asked.count == 2)
            #expect(try await ming.reads("2026-01-12", "09:01") == Self.claudes)
            #expect(try await lin.reads("2026-01-12", "09:01") == rice)

            // Lin's stays when Ming undoes something, and Lin can't undo anything of Ming's.
            _ = try await ming.diary.undo(entries[0], in: lin.browser, at: Ming.now("2026-01-12", "09:02"))
            #expect(try await ming.reads("2026-01-12", "09:03") == Self.claudes)
            _ = try await ming.diary.undo(entries[0], in: ming.browser, at: Ming.now("2026-01-12", "09:04"))
            #expect(try await ming.lines("SELECT words FROM weekly_summaries WHERE words IS NOT NULL") == [rice])
        }
    }
}

/// Answers with what the test wants, and remembers what it was asked.
final class StandInClaude: Sendable {
    private let lists = Mutex<[String]>([])
    private let writes: @Sendable (String) async throws -> String

    init(_ writes: @escaping @Sendable (String) async throws -> String) {
        self.writes = writes
    }

    var asked: [String] { lists.withLock { $0 } }

    var writer: StandInWriter {
        StandInWriter(
            writes: { facts in
                self.lists.withLock { $0.append(facts) }
                return try await self.writes(facts)
            }, price: 11_000)
    }
}

extension WeekTests.Ming {
    /// On three days of the first whole week in January.
    @discardableResult
    func writeAboutBeans() async throws -> [UUID] {
        [
            try await write("bean soup with beans at noon", "2026-01-05", "13:00"),
            try await write("beans at noon", "2026-01-07", "13:00"),
            try await write("bean soup with beans at noon", "2026-01-09", "13:00"),
        ]
    }

    /// Runs the job once.
    func look(for claude: StandInClaude, _ date: String, _ clock: String) async throws {
        let now = try Self.now(date, clock)
        let writer = try WeekWriter.forTests(diary, writer: claude.writer, now: { now })
        await MondayMorning(diary: diary, writer: writer, now: { now }).lookAtLastWeek()
    }

    /// What the page says about last week, or about another one.
    func reads(_ date: String, _ clock: String, week monday: String? = nil) async throws -> String? {
        guard let theirs = try await week(monday ?? "2026-01-05", now: (date, clock)) else { return nil }
        return try Handlers.forTests(diary: diary).shown(theirs).counts?.map(\.words).joined()
    }

    func lines(_ query: PostgresQuery) async throws -> [String] {
        try await diary.postgres.query(query, logger: diary.logger).collect().map { try $0.decode(String.self) }
    }
}
