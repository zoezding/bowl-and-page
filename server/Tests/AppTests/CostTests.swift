import Foundation
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// What Claude costs, and the foods that nobody has decided about. These need a real PostgreSQL.
@Suite
struct CostTests {
    private let logger = Logger(label: "cost-tests")

    @Test
    func everyAnswerOfClaudeCountsForItsDay() async throws {
        let answers = Mutex(0)
        // The first answer is of no use, so Claude gets asked once more.
        let reader = StandIn(
            reads: { _ in
                let isFirst = answers.withLock { $0 += 1; return $0 == 1 }
                if isFirst { throw ReadingError.wrongShape }
                return .nothing
            },
            price: 180
        )
        try await withDiary { diary, invite in
            for (time, words) in [("20T23:59", "toast"), ("21T00:00", "soup"), ("21T12:00", "rice")] {
                let moment = try Date("2026-12-\(time):00Z", strategy: .iso8601)
                let writing = Writing(words: words, invite: invite, tickedIn: .gmt)
                _ = try await diary.save(writing, at: moment)
                let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, now: { moment })
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            #expect(try await usage(in: diary.postgres) == ["2026-12-20 2 360", "2026-12-21 2 360"])
        }
    }

    /// The entry matters more than its price.
    @Test
    func withoutTheTableTheEntryIsStillSorted() async throws {
        try await withDiary { diary, invite in
            try await diary.postgres.query("DROP TABLE usage", logger: logger)
            let writing = Writing(words: "toast", invite: invite, tickedIn: .gmt)
            _ = try await diary.save(writing, at: .now)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: StandIn())
            #expect(await sorter.processEntry(writing.id) == .saved)
        }
    }

    /// In cents: the seven days before, then yesterday. A day without entries has no row.
    @Test(arguments: [
        ([10, 10, 10, 10, 10, 10, 10], 31, "US$0.10"),
        ([10, 10, 10, 10, 10, 10, 10], 30, nil),
        // A Monday, with the summaries. The one before was as dear.
        ([1, 1, 1, 1, 1, 1, 20], 25, nil),
        ([1, 1, 20], 61, "US$0.20"),
        // The very first day.
        ([], 11, "US$0.00"),
        ([], 10, nil),
        // Eight days ago doesn't count any more.
        ([], 40, "US$0.00"),
    ])
    func zoeHearsOnceWhenADayCostsALotMore(before: [Int], yesterday: Int, dearest: String?) async throws {
        try await withDiary { diary, _ in
            let postgres = diary.postgres
            for (daysAgo, cents) in [(9, 1000)] + before.enumerated().map({ ($0.offset + 2, $0.element) })
                + [(1, yesterday), (0, 5000)]
            {
                try await postgres.query(
                    """
                    INSERT INTO usage (day, calls, microdollars)
                    VALUES ('2026-12-24'::date - \(daysAgo)::int, 1, \(cents * 10_000))
                    """,
                    logger: logger
                )
            }
            let messages = Mutex<[String]>([])
            let now = try Date("2026-12-24T00:10:00Z", strategy: .iso8601)
            // Two servers, and one that starts again. None knows what the others told her.
            for _ in 1...3 {
                let toZoe = Logger(label: "tests") { _ in
                    ErrorsToZoe(tell: { text in messages.withLock { $0.append(text) } })
                }
                await lookAtTheCost(in: postgres, at: now, logger: toZoe)
            }
            let expected = dearest.map {
                "Claude cost a lot more than usual\ncost: US$0.\(yesterday)\nday: 2026-12-23\nmost in the week before: \($0)"
            }
            #expect(messages.withLock { $0 } == [expected].compactMap(\.self))
        }
    }

    // MARK: The list

    @Test
    func theListOfUndecidedFoodsHasNoNameAndNoEntry() async throws {
        let notSaid = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            let foods = ["Gochujang", "gochujang", "tamagoyaki", "rice", words].filter(words.contains)
            reading.meals = [
                .init(
                    dish: "", dishIsPlural: false, time: notSaid,
                    foods: foods.map { .init(words: $0, food: $0 == "rice" ? "rice" : "unknown") }
                )
            ]
            return reading
        }
        try await withSite(reader: reader) { client, config in
            #expect(try await undecidedFoods(config: config) == "content/foods.json knows every food so far.")
            for (name, words) in [
                ("Ming", "Gochujang on rice, all alone in the kitchen again"),
                ("Lin", "Rolled tamagoyaki in gochujang while the zebra slept"),
            ] {
                let friend = Browser(invite: try await newCode([name], config: config))
                #expect(try await friend.write(words, start: Start(), in: client).status == .ok)
            }
            // Here Claude copied the whole entry too.
            #expect(try await undecidedFoods(config: config) == "2\tgochujang\n1\ttamagoyaki")
        }
    }

    private func usage(in postgres: PostgresClient) async throws -> [String] {
        try await postgres.query(
            "SELECT day::text || ' ' || calls || ' ' || microdollars FROM usage ORDER BY day", logger: logger
        ).collect().map { try $0.decode(String.self) }
    }
}
