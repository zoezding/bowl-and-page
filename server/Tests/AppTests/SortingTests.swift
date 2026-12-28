import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// The words are saved first, and Claude sorts them second. Most of these need a real PostgreSQL.
@Suite
struct SortingTests {
    private let logger = Logger(label: "sorting-tests")

    // MARK: What is saved

    @Test
    func whatClaudeFoundIsSavedWithItsTimes() async throws {
        let words = "🍜 Ramen with an egg at 8, so full by 10. Green tea helps you live longer. I have diabetes."
        let reader = StandIn { _ in
            var reading = EntryReading.nothing
            reading.healthNotes = [.diabetes]
            reading.meals = [
                .init(
                    dish: "ramen", dishIsPlural: false, time: at("8:00"),
                    foods: [.init(words: "Ramen", food: "noodles"), .init(words: "eggs", food: "unknown")]
                )
            ]
            reading.feelings = [.init(words: "so full", kind: .full, meal: 1, time: at("10:00"))]
            reading.claims = [
                .init(words: "Green tea helps you live longer", food: "tea", saysAvoid: false, aboutDieting: false)
            ]
            return reading
        }
        try await withDiary { diary, invite in
            // 22:30 in Toronto, and already the next day in London.
            let id = try await write(words, at: "2026-12-27T03:30:00Z", with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(id) == .saved)

            let zone = "America/Toronto"
            #expect(
                try await everything(in: diary.postgres) == [
                    "entry sorted true none stand-in",
                    "meal 1 ramen false 2026-12-27 01:00 \(zone) 2026-12-26",
                    // An emoji counts as two, and these words aren't in the entry.
                    "food 1 noodles Ramen 3", "food 2 undecided eggs nowhere",
                    "feeling 1 full so full 2026-12-27 03:00 \(zone) 2026-12-26 after ramen",
                    "claim 1 tea Green tea helps you live longer false false",
                    "note diabetes",
                ])
        }
    }

    /// "So full" an hour after lunch is about that lunch, and never about someone else's.
    @Test
    func aFeelingAloneBelongsToTheirOwnLastMeal() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            if words == "so full" {
                reading.feelings = [.init(words: words, kind: .full, meal: 0, time: at(""))]
            } else {
                reading.meals = [.init(dish: words, dishIsPlural: false, time: at(""), foods: [])]
            }
            return reading
        }
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            var ming: SessionToken?
            for (words, time, isMing) in [
                ("ramen", "12:00", true), ("someone else's pizza", "12:30", false), ("so full", "13:00", true),
            ] {
                let writing = Writing(words: words, browser: isMing ? ming : nil, invite: invite, tickedIn: .gmt)
                let moment = try Date("2026-12-26T\(time):00Z", strategy: .iso8601)
                let saved = try await diary.save(writing, at: moment)
                if isMing { ming = try ming ?? newBrowser(saved) }
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            let feelings = try await everything(in: diary.postgres).filter { $0.hasPrefix("feeling") }
            #expect(feelings == ["feeling 1 full so full 2026-12-26 13:00 GMT 2026-12-26 after ramen"])
        }
    }

    /// The site shows where to get help, and uses nothing else. The others only get this far when nobody
    /// waits for an answer any more.
    @Test(arguments: [
        (EntryReading.Safety.restricting, EntryReading.Situation.log),
        (.emergency, .log), (.allClear, .unrelated), (.allClear, .question), (.allClear, .notEaten),
    ])
    func someEntriesLeaveOnlyTheirWords(safety: EntryReading.Safety, situation: EntryReading.Situation) async throws {
        let reader = StandIn { _ in
            var reading = EntryReading.nothing
            reading.safety = safety
            reading.situation = situation
            reading.healthNotes = [.pregnancy]
            reading.meals = [.init(dish: "toast", dishIsPlural: false, time: at(""), foods: [])]
            return reading
        }
        try await withDiary { diary, invite in
            let id = try await write("toast", with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(id) == .saved)
            #expect(try await everything(in: diary.postgres) == ["entry sorted true \(safety.rawValue) stand-in"])
        }
    }

    // MARK: When Claude doesn't answer

    @Test
    func onceClaudeIsBackTheEntryIsSortedByItself() async throws {
        let claude = Claude(answers: false)
        try await withDiary { diary, invite in
            let clock = TestClock()
            let id = try await write("toast", at: clock.now, with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: claude.reader, now: { clock.now })
            #expect(await sorter.processEntry(id) == .waits)
            #expect(try await everything(in: diary.postgres) == ["entry waiting"])

            claude.answers.withLock { $0 = true }
            clock.move(by: 14)
            await sorter.sortWhatIsDue()
            #expect(claude.asked == 1)

            clock.move(by: 1)
            await sorter.sortWhatIsDue()
            #expect(claude.asked == 2)
            #expect(try await everything(in: diary.postgres).contains("entry sorted true none stand-in"))

            // And then it's done.
            clock.move(by: 60 * 60)
            await sorter.sortWhatIsDue()
            #expect(claude.asked == 2)
        }
    }

    @Test
    func theWaitsGrowAndEndAfterADay() async throws {
        try await withDiary { diary, invite in
            let clock = TestClock()
            _ = try await write("toast", at: clock.now, with: invite, in: diary)
            let claude = Claude(answers: false)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: claude.reader, now: { clock.now })
            let start = clock.now
            clock.move(by: EntrySorter.headStart)
            var waits: [Int] = []
            while try await everything(in: diary.postgres) == ["entry waiting"] {
                try #require(waits.count < 100)
                let before = clock.now
                await sorter.sortWhatIsDue()
                try await clock.moveToNextTry(in: diary.postgres)
                waits.append(Int(clock.now.timeIntervalSince(before).rounded()))
            }
            #expect(waits.prefix(6) == [15, 60, 300, 1800, 3600, 3600])
            #expect(waits.dropFirst(4).allSatisfy { $0 == 3600 })
            let hours = clock.now.timeIntervalSince(start) / 3600
            #expect(hours > 24 && hours < 26)
            #expect(try await everything(in: diary.postgres) == ["entry given_up"])
            #expect(try await words(in: diary.postgres) == ["toast"])
        }
    }

    /// An error in the log reaches Zoe. One that is over a minute later isn't worth that.
    @Test(arguments: [(529, 3), (429, 3), (401, 1), (400, 1)])
    func zoeHearsWhenItLasts(status: Int, tries: Int) async throws {
        let claude = Claude(answers: false, error: ReadingError.refusedRequest(status: status, message: "Odd"))
        try await withDiary { diary, invite in
            let clock = TestClock()
            _ = try await write("toast", at: clock.now, with: invite, in: diary)
            let messages = Mutex<[String]>([])
            let logger = Logger(label: "tests") { _ in
                ErrorsToZoe(tell: { text in messages.withLock { $0.append(text) } }, now: { clock.now })
            }
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: claude.reader, logger: logger, now: { clock.now }
            )
            clock.move(by: EntrySorter.headStart)
            while messages.withLock({ $0.isEmpty }) {
                try #require(claude.asked < 10)
                await sorter.sortWhatIsDue()
                try await clock.moveToNextTry(in: diary.postgres)
            }
            #expect(claude.asked == tries)
            #expect(messages.withLock { $0 } == ["Could not sort an entry\nwhy: Claude answered \(status)"])
        }
    }

    /// Without money or with a wrong key, Claude refuses every request, for as long as that takes.
    @Test
    func whileTheMoneyIsUsedUpTheDayStandsStill() async throws {
        let claude = Claude(answers: false, error: ReadingError.refusedRequest(status: 400, message: ""))
        try await withDiary { diary, invite in
            let clock = TestClock()
            _ = try await write("toast", at: clock.now, with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: claude.reader, now: { clock.now })
            clock.move(by: EntrySorter.headStart)
            for _ in 1...80 {
                await sorter.sortWhatIsDue()
                try await clock.moveToNextTry(in: diary.postgres)
            }
            // More than three days later.
            #expect(claude.asked == 80)
            #expect(try await everything(in: diary.postgres) == ["entry waiting"])
            claude.answers.withLock { $0 = true }
            await sorter.sortWhatIsDue()
            #expect(try await everything(in: diary.postgres).contains("entry sorted true none stand-in"))
        }
    }

    @Test
    func anAnswerInTheWrongShapeGetsASecondChance() async throws {
        let asked = Mutex(0)
        let reader = StandIn { _ in
            let isFirst = asked.withLock { $0 += 1; return $0 == 1 }
            if isFirst { throw ReadingError.wrongShape }
            return .nothing
        }
        try await withDiary { diary, invite in
            let id = try await write("toast", with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(id) == .saved)
        }
    }

    // MARK: Two servers, and one that stops

    /// Otherwise the loop could take it away from the request, and they would read
    /// "Still sorting it out" for no reason.
    @Test
    func aNewEntryIsLeftToItsOwnRequest() async throws {
        let claude = Claude(answers: true)
        try await withDiary { diary, invite in
            let clock = TestClock()
            _ = try await write("toast", at: clock.now, with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: claude.reader, now: { clock.now })
            await sorter.sortWhatIsDue()
            #expect(claude.asked == 0)
            clock.move(by: 2)
            await sorter.sortWhatIsDue()
            #expect(claude.asked == 1)
        }
    }

    @Test
    func twoServersSortAnEntryOnce() async throws {
        let claude = Claude(answers: true, after: .milliseconds(100))
        try await withDiary { diary, invite in
            let id = try await write("toast", at: .now - 60, with: invite, in: diary)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: claude.reader)
            let results = await withTaskGroup(of: EntrySorter.Result.self) { group in
                for _ in 1...4 {
                    group.addTask { await sorter.processEntry(id) }
                    group.addTask { await sorter.sortWhatIsDue(); return .waits }
                }
                return await group.reduce(into: []) { $0.append($1) }
            }
            #expect(claude.asked == 1)
            #expect(results.count { $0 == .saved } <= 1)
            #expect(try await everything(in: diary.postgres).filter { $0.hasPrefix("meal") }.count == 1)
        }
    }

    /// It stops while Claude reads. Its claim runs out, and then another one starts over.
    @Test
    func aServerThatStopsInTheMiddleLosesNothing() async throws {
        let stopping = Claude(answers: true, after: .seconds(60))
        let next = Claude(answers: true)
        try await withDiary { diary, invite in
            let clock = TestClock()
            let id = try await write("toast", at: clock.now, with: invite, in: diary)
            func sorter(_ claude: Claude) throws -> EntrySorter {
                try EntrySorter.forTests(diary.postgres, reader: claude.reader, now: { clock.now })
            }
            let first = try sorter(stopping)
            let server = Task { await first.processEntry(id) }
            while stopping.asked == 0 { try await Task.sleep(for: .milliseconds(5)) }
            server.cancel()
            #expect(await server.value == .waits)
            #expect(try await everything(in: diary.postgres) == ["entry waiting"])

            clock.move(by: 89)
            try await sorter(next).sortWhatIsDue()
            #expect(next.asked == 0)
            clock.move(by: 1)
            try await sorter(next).sortWhatIsDue()
            #expect(try await everything(in: diary.postgres).contains("entry sorted true none stand-in"))
        }
    }

    /// Claude took so long that someone else was allowed to start over, and was done first.
    @Test
    func anAnswerThatComesTooLateChangesNothing() async throws {
        try await withDiary { diary, invite in
            let clock = TestClock()
            let id = try await write("toast", at: clock.now, with: invite, in: diary)
            let next = try EntrySorter.forTests(diary.postgres, reader: Claude(answers: true).reader, now: { clock.now })
            let late = StandIn { words in
                clock.move(by: 90)
                await next.sortWhatIsDue()
                var reading = EntryReading.nothing
                reading.claims = [.init(words: words, food: "bread", saysAvoid: false, aboutDieting: false)]
                return reading
            }
            let first = try EntrySorter.forTests(diary.postgres, reader: late, now: { clock.now })
            #expect(await first.processEntry(id) == .waits)
            let kinds = try await everything(in: diary.postgres).compactMap { $0.split(separator: " ").first }
            #expect(kinds == ["entry", "meal"])
        }
    }

    @Test
    func whoeverIsGoneByThenLeavesNothing() async throws {
        try await withDiary { diary, invite in
            let id = try await write("toast", with: invite, in: diary)
            let reader = StandIn { words in
                try await diary.postgres.query("DELETE FROM users", logger: logger)
                return .toast(words)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(id) == .waits)
            #expect(try await everything(in: diary.postgres).isEmpty)
        }
    }

    // MARK: On the site

    /// The first server has no key. The next one has, and looks at the queue every five seconds.
    @Test
    func whatWaitedForAKeyIsSortedAfterTheStart() async throws {
        try await withSite(reader: nil) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let reply = try await ming.write("Toast", start: Start(), in: client)
            #expect(reply.status == .accepted)
            #expect(reply.written?.left == 2)
            ming.session = reply.session
            let days = try await ming.days(in: client)
            #expect(days?.first?.entries.map(\.state) == ["waiting"])

            try await buildApplication(config: config, reader: StandIn()).test(.router) { [ming] client in
                var state = "waiting"
                for _ in 1...300 where state == "waiting" {
                    try await Task.sleep(for: .milliseconds(100))
                    state = try await ming.days(in: client)?.first?.entries.first?.state ?? "gone"
                }
                #expect(state == "sorted")
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func afterTenSecondsTheAnswerSaysThatItIsStillBeingSorted() async throws {
        var handlers = try Handlers.forTests(diary: AlwaysWritten())
        #expect(handlers.patience == .seconds(10))
        #expect(try await write("Toast", to: handlers).status == .ok)
        handlers.sortEntry = { _, _ in .waits }
        #expect(try await write("Toast", to: handlers).status == .accepted)

        let (claude, answers) = AsyncStream.makeStream(of: Void.self)
        let (results, result) = AsyncStream.makeStream(of: String.self)
        handlers.patience = .milliseconds(50)
        handlers.sortEntry = { _, _ in
            for await _ in claude {}
            result.yield(Task.isCancelled ? "called off" : "sorted")
            return .saved
        }
        let reply = try await write("Toast", to: handlers)
        #expect(reply.status == .accepted)
        #expect(reply.written?.left == 2)
        // It goes on by itself.
        answers.finish()
        #expect(await results.first { _ in true } == "sorted")
    }

    @Test(.timeLimit(.minutes(1)))
    func inAnEmergencyNobodyWaitsForClaude() async throws {
        let (claude, answers) = AsyncStream.makeStream(of: Void.self)
        var handlers = try Handlers.forTests(diary: AlwaysWritten())
        handlers.patience = .seconds(60 * 60)
        handlers.sortEntry = { _, _ in
            for await _ in claude {}
            return .saved
        }
        let reply = try await write("Ate peanuts, can't breathe", to: handlers)
        #expect(reply.status == .accepted)
        answers.finish()
    }

    // MARK: Helpers

    /// The words of a new friend, on trial in Toronto.
    private func write(
        _ words: String, at moment: Date = .now, with invite: InviteCode, in diary: DatabaseDiary
    ) async throws -> UUID {
        let toronto = try #require(TimeZone(identifier: "America/Toronto"))
        let writing = Writing(words: words, invite: invite, tickedIn: toronto)
        _ = try newBrowser(await diary.save(writing, at: moment))
        return writing.id
    }

    private func write(
        _ words: String, at moment: String, with invite: InviteCode, in diary: DatabaseDiary
    ) async throws -> UUID {
        try await write(words, at: Date(moment, strategy: .iso8601), with: invite, in: diary)
    }

    private func write(_ words: String, to handlers: Handlers) async throws -> Reply {
        let app = Application(router: try buildRouter(handlers: handlers))
        return try await app.test(.router) { try await Browser().write(words, in: $0) }
    }

    private func words(in postgres: PostgresClient) async throws -> [String] {
        try await postgres.query("SELECT words FROM entries", logger: logger).collect().map {
            try $0.decode(String.self)
        }
    }

    /// Every table that sorting fills, one line for each row.
    private func everything(in postgres: PostgresClient) async throws -> [String] {
        try await postgres.query(
            """
            SELECT concat_ws(' ', 'entry', state, in_english::text, safety, prompt_version) FROM entries
            UNION ALL SELECT concat_ws(' ', 'meal', position, dish, dish_is_plural::text,
              to_char(eaten_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI'), time_zone, day) FROM meals
            UNION ALL SELECT concat_ws(' ', 'food', position, coalesce(food, 'undecided'), words,
              coalesce(starts_at::text, 'nowhere')) FROM meal_foods
            UNION ALL SELECT concat_ws(' ', 'feeling', f.position, kind, words,
              to_char(felt_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI'), f.time_zone, f.day, 'after ' || dish)
              FROM feelings f LEFT JOIN meals ON meals.id = meal_id
            UNION ALL SELECT concat_ws(' ', 'claim', position, coalesce(food, 'none'), words,
              says_avoid::text, about_dieting::text) FROM claims
            UNION ALL SELECT concat_ws(' ', 'note', kind) FROM health_notes
            """,
            logger: logger
        ).collect().map { try $0.decode(String.self) }
    }
}

/// What the words say about a time. Empty when they say nothing.
private func at(_ clock: String) -> EntryReading.Time {
    .init(day: .notSaid, clock: clock, half: .notSaid, part: .notSaid)
}

extension EntryReading {
    fileprivate static func toast(_ words: String) -> EntryReading {
        var reading = EntryReading.nothing
        reading.meals = [.init(dish: words, dishIsPlural: false, time: at(""), foods: [])]
        return reading
    }
}

/// Finds one meal in every entry, once it answers.
private final class Claude: Sendable {
    let answers: Mutex<Bool>
    private let count = Mutex(0)
    private let error: any Error
    private let time: Duration

    init(
        answers: Bool, after time: Duration = .zero,
        error: any Error = ReadingError.refusedRequest(status: 529, message: "Overloaded")
    ) {
        self.answers = Mutex(answers)
        self.time = time
        self.error = error
    }

    var asked: Int { count.withLock { $0 } }

    var reader: StandIn {
        StandIn { words in
            self.count.withLock { $0 += 1 }
            try await Task.sleep(for: self.time)
            guard self.answers.withLock({ $0 }) else { throw self.error }
            return .toast(words)
        }
    }
}

/// Only moves when a test says so. On Linux a clock counts finer than PostgreSQL saves, so this one
/// does too.
final class TestClock: Sendable {
    private let moment: Mutex<Date>

    init(at moment: Date = .now + 0.000_000_4) {
        self.moment = Mutex(moment)
    }

    var now: Date { moment.withLock { $0 } }

    func move(by seconds: Double) {
        moment.withLock { $0 += seconds }
    }

    func set(to other: Date) {
        moment.withLock { $0 = other }
    }

    func moveToNextTry(in postgres: PostgresClient) async throws {
        let rows = try await postgres.query("SELECT next_try_at FROM entries", logger: Logger(label: "tests")).collect()
        let next = try #require(rows.first).decode(Date.self)
        moment.withLock { $0 = next }
    }
}
