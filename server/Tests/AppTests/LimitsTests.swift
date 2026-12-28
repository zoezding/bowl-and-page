import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// What stops one person, or a program, from using up the month's money for everyone else. At each limit the words
/// are saved, or stay in the box. These need a real PostgreSQL.
@Suite
struct LimitsTests {
    private let logger = Logger(label: "limits-tests")

    // MARK: One person in a day

    @Test
    func claudeReadsOnlySoMuchOfOnePersonInADay() async throws {
        let claude = Claude()
        try await withDiary { diary, invite in
            let clock = TestClock(at: try Date("2026-12-24T20:00:00Z", strategy: .iso8601))
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: claude.reader, readings: DailyLimit(2), now: { clock.now })
            func write(
                _ words: String, in browser: SessionToken? = nil
            ) async throws -> (EntrySorter.Result, Saved) {
                clock.move(by: 1)
                let writing = Writing(words: words, browser: browser, invite: invite, tickedIn: .gmt)
                let saved = try await diary.save(writing, at: clock.now)
                return (await sorter.processEntry(writing.id), saved)
            }
            let (first, saved) = try await write("toast")
            let ming = try newBrowser(saved)
            #expect(first == .saved)
            #expect(try await write("soup", in: ming).0 == .saved)
            for words in ["rice", "tea"] { #expect(try await write(words, in: ming).0 == .waits) }
            #expect(
                try await states(in: diary.postgres)
                    == ["toast sorted", "soup sorted", "rice waiting", "tea waiting"])

            // Someone else still can, and the loop leaves the others alone until midnight.
            #expect(try await write("eggs").0 == .saved)
            clock.set(to: try Date("2026-12-24T23:59:59Z", strategy: .iso8601))
            await sorter.sortWhatIsDue()
            #expect(claude.read == ["toast", "soup", "eggs"])
            clock.move(by: 1)
            await sorter.sortWhatIsDue()
            #expect(claude.read == ["toast", "soup", "eggs", "rice", "tea"])
            #expect(try await states(in: diary.postgres).allSatisfy { $0.hasSuffix("sorted") })
            // Those two were all of the new day.
            #expect(try await write("beans", in: ming).0 == .waits)
        }
    }

    @Test
    func changingAnEntryAgainAndAgainCountsToo() async throws {
        let claude = Claude()
        try await withDiary { diary, invite in
            let clock = TestClock(at: try Date("2026-12-24T20:00:00Z", strategy: .iso8601))
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: claude.reader, readings: DailyLimit(3), now: { clock.now })
            let writing = Writing(words: "toast", invite: invite, tickedIn: .gmt)
            let ming = try newBrowser(await diary.save(writing, at: clock.now))
            #expect(await sorter.processEntry(writing.id) == .saved)
            let changes: [(String, EntrySorter.Result)] = [("soup", .saved), ("rice", .saved), ("tea", .waits)]
            for (words, result) in changes {
                _ = try await diary.edit(writing.id, making: EntryChange(words: words), in: ming, at: clock.now)
                #expect(await sorter.processEntry(writing.id) == result)
            }
            #expect(claude.read == ["toast", "soup", "rice"])
            clock.move(by: 24 * 60 * 60)
            await sorter.sortWhatIsDue()
            #expect(claude.read == ["toast", "soup", "rice", "tea"])
        }
    }

    /// Otherwise a Claude that is down for a day would use up their readings, too.
    @Test
    func tryingAgainIsNotAnotherReading() async throws {
        let claude = Claude(answers: false)
        try await withDiary { diary, invite in
            let clock = TestClock(at: try Date("2026-12-24T12:00:00Z", strategy: .iso8601))
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: claude.reader, readings: DailyLimit(2), now: { clock.now })
            let toast = Writing(words: "toast", invite: invite, tickedIn: .gmt)
            let ming = try newBrowser(await diary.save(toast, at: clock.now))
            #expect(await sorter.processEntry(toast.id) == .waits)
            for _ in 1...5 {
                try await clock.moveToNextTry(in: diary.postgres)
                await sorter.sortWhatIsDue()
            }
            claude.answers.withLock { $0 = true }
            try await clock.moveToNextTry(in: diary.postgres)
            await sorter.sortWhatIsDue()
            #expect(claude.read == Array(repeating: "toast", count: 7))

            let soup = Writing(words: "soup", browser: ming)
            _ = try await diary.save(soup, at: clock.now)
            #expect(await sorter.processEntry(soup.id) == .saved)
        }
    }

    // MARK: Everyone in a month

    @Test
    func onceTheMoneyIsUsedUpEveryoneWaitsForTheNextMonth() async throws {
        let claude = Claude(price: 180)
        try await withDiary { diary, invite in
            let postgres = diary.postgres
            // The month before doesn't count.
            try await postgres.query(
                """
                INSERT INTO usage (day, calls, microdollars)
                VALUES ('2026-11-30', 1, 9000000), ('2026-12-01', 1, 4000000), ('2026-12-24', 1, 999700)
                """,
                logger: logger
            )
            let messages = Mutex<[String]>([])
            let toZoe = Logger(label: "tests") { _ in
                ErrorsToZoe(tell: { text in messages.withLock { $0.append(text) } })
            }
            let clock = TestClock(at: try Date("2026-12-24T12:00:00Z", strategy: .iso8601))
            let sorter = try EntrySorter.forTests(postgres, reader: claude.reader, logger: toZoe, now: { clock.now })
            // The second one crosses the line, and nobody asks about the third.
            let entries: [(String, EntrySorter.Result)] = [("toast", .saved), ("soup", .saved), ("rice", .waits)]
            for (words, result) in entries {
                clock.move(by: 1)
                let writing = Writing(words: words, invite: invite, tickedIn: .gmt)
                _ = try await diary.save(writing, at: clock.now)
                #expect(await sorter.processEntry(writing.id) == result)
            }
            #expect(messages.withLock { $0 } == ["Claude's money for this month is used up\nlimit: US$5"])

            clock.set(to: try Date("2026-12-31T23:59:59Z", strategy: .iso8601))
            await sorter.sortWhatIsDue()
            #expect(claude.read == ["toast", "soup"])
            #expect(try await states(in: postgres) == ["toast sorted", "soup sorted", "rice waiting"])
            clock.move(by: 1)
            await sorter.sortWhatIsDue()
            #expect(claude.read == ["toast", "soup", "rice"])
            #expect(messages.withLock { $0.count } == 1)
        }
    }

    /// The list of words for an emergency doesn't need Claude.
    @Test
    func withoutMoneyTheSiteStillSavesAndHelps() async throws {
        let claude = Claude()
        let nothing: [AbsoluteConfigKey: ConfigValue] = [
            "claude.dollars.per.month": ConfigValue(.int(0), isSecret: false)
        ]
        try await withSite(reader: claude.reader, settings: nothing) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = try await ming.write("Toast", start: Start(), in: client)
            #expect(toast.status == .accepted)
            ming.session = toast.session
            #expect(try await ming.write("Ate peanuts, can’t breathe", in: client).status == .accepted)
            let entries = try #require(try await ming.days(in: client)?.first?.entries)
            #expect(entries.map(\.state) == ["waiting", "waiting"])
            #expect(entries.map(\.help) == [nil, "Call 911 or your local emergency number now."])
            #expect(claude.read.isEmpty)
        }
    }

    // MARK: New trials

    @Test
    func onlySoManyPeopleStartInADay() async throws {
        let few: [AbsoluteConfigKey: ConfigValue] = [
            "trials.per.address": ConfigValue(.int(2), isSecret: false),
            "trials.per.day": ConfigValue(.int(3), isSecret: false),
        ]
        let start = Start(livesIn: "canada")
        try await withSite(isOpen: true, settings: few) { client, config in
            var first = Browser(address: "203.0.113.7")
            // Without the ticks nobody starts, so this doesn't count.
            #expect(try await first.write("Toast", in: client).status == .forbidden)
            first.session = try await first.write("Toast", start: start, in: client).session
            let second = Browser(address: "203.0.113.7")
            #expect(try await second.write("Soup", start: start, in: client).status == .ok)
            // However often they try, the place of someone else isn't gone.
            for _ in 1...3 {
                let refused = try await second.write("Rice", start: start, in: client)
                #expect(refused.status == .conflict && refused.text == #"{"why":"full_today"}"#)
                #expect(refused.cookies.isEmpty)
            }
            let elsewhere = Browser(address: "203.0.113.8")
            #expect(try await elsewhere.write("Tea", start: start, in: client).status == .ok)
            // Now all three are gone.
            let last = Browser(address: "203.0.113.9")
            #expect(try await last.write("Eggs", start: start, in: client).status == .conflict)
            #expect(try await count("users", config: config) == 3)
            #expect(try await count("entries", config: config) == 3)
            // Whoever has started goes on.
            #expect(try await first.write("Beans", in: client).status == .ok)
        }
    }

    /// Then only friends with an invite get in, and a link has three entries for all who open it.
    @Test
    func whileTheSiteIsClosedNobodyIsCounted() async throws {
        let none: [AbsoluteConfigKey: ConfigValue] = [
            "trials.per.address": ConfigValue(.int(0), isSecret: false),
            "trials.per.day": ConfigValue(.int(0), isSecret: false),
        ]
        try await withSite(settings: none) { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            #expect(try await ming.write("Toast", start: Start(), in: client).status == .ok)
        }
    }

    // MARK: Helpers

    /// Every entry, the earliest first.
    private func states(in postgres: PostgresClient) async throws -> [String] {
        try await postgres.query(
            "SELECT coalesce(edited_words, words) || ' ' || state FROM entries ORDER BY written_at",
            logger: logger
        ).collect().map { try $0.decode(String.self) }
    }
}

/// Remembers what it read.
private final class Claude: Sendable {
    let answers: Mutex<Bool>
    private let price: Int
    private let words = Mutex<[String]>([])

    init(answers: Bool = true, price: Int = 0) {
        self.answers = Mutex(answers)
        self.price = price
    }

    var read: [String] { words.withLock { $0 } }

    var reader: StandIn {
        StandIn(
            reads: { words in
                self.words.withLock { $0.append(words) }
                guard self.answers.withLock({ $0 }) else {
                    throw ReadingError.refusedRequest(status: 529, message: "Overloaded")
                }
                return .nothing
            }, price: price)
    }
}
