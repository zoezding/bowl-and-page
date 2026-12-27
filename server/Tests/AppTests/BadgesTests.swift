import API
import BadgeRules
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

/// The badge an entry brings, and what becomes of it. These need a real PostgreSQL.
@Suite
struct BadgesTests {
    private let logger = Logger(label: "badges-tests")

    /// Gives the first of these that they don't have yet.
    private static let inOrder: PickBadge = { facts in
        // Slow enough for others to come in between, if nothing stopped them.
        try await Task.sleep(for: .milliseconds(20))
        return ["iron", "water", "fats", "bones", "colours", "the-route"]
            .first { !facts.found.contains($0) }
            .map { BroughtBadge(badge: $0, food: "beef") }
    }

    private static let soup = StandIn { _ in
        let time = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        var reading = EntryReading.nothing
        reading.meals = [
            .init(
                dish: "soup", dishIsPlural: false, time: time,
                foods: [.init(words: "Soup", food: "broth"), .init(words: "zebra", food: "unknown")]),
            .init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: "beef", food: "beef")]),
        ]
        reading.feelings = [.init(words: "so full", kind: .full, meal: 1, time: time)]
        reading.claims = [.init(words: "good for you", food: "beef", saysAvoid: false, aboutDieting: false)]
        return reading
    }

    // MARK: Which one it brings

    @Test
    func theRulesGetEverythingInTheEntry() async throws {
        let asked = Mutex<[EntryFacts]>([])
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: Self.soup) { facts in
                asked.withLock { $0.append(facts) }
                return try await Self.inOrder(facts)
            }
            var browser: SessionToken?
            for _ in 1...2 {
                let writing = Writing(
                    words: "🍜 Soup with zebra, then beef. So full, and it's good for you", browser: browser,
                    invite: invite, tickedIn: .gmt)
                let saved = try await diary.save(writing, at: .now)
                browser = try browser ?? newBrowser(saved)
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            let facts = asked.withLock { $0 }
            #expect(facts.map(\.foods) == [["broth", nil, "beef"], ["broth", nil, "beef"]])
            #expect(facts.map(\.feelings) == [["full"], ["full"]])
            #expect(facts.map(\.hasClaim) == [true, true])
            #expect(facts.map(\.found) == [[], ["iron"]])

            // The badge flies out of the word that brought it.
            let entries = try await diary.days(in: try #require(browser), at: .now)?.days.first?.entries
            let place = EntryBadge.Place(start: 25, length: 4)
            #expect(
                entries?.map(\.badge) == [.init(id: "iron", broughtBy: place), .init(id: "water", broughtBy: place)])
        }
    }

    @Test
    func entriesAtTheSameMomentNeverBringTheSameBadge() async throws {
        try await withDiary { diary, invite in
            let first = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: .now))
            var entries = [first.id]
            for _ in 1...4 {
                let next = Writing(words: "Soup", browser: browser)
                _ = try await diary.save(next, at: .now)
                entries.append(next.id)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: Self.soup, pickBadge: Self.inOrder)
            let results = await withTaskGroup(of: EntrySorter.Result.self) { group in
                for entry in entries { group.addTask { await sorter.processEntry(entry) } }
                return await group.reduce(into: []) { $0.append($1) }
            }
            #expect(results == Array(repeating: .saved, count: 5))
            let badges = try await diary.days(in: browser, at: .now)?.days.first?.entries.compactMap(\.badge?.id)
            #expect(Set(badges ?? []) == ["iron", "water", "fats", "bones", "colours"])
        }
    }

    /// Someone who sends an entry again has its row, and lets their new browser in. Meanwhile the sorter
    /// has the person, and waits for the entry. With a stricter lock, both would wait forever.
    @Test(.timeLimit(.minutes(1)))
    func anotherBrowserGetsInMeanwhile() async throws {
        try await withDiary { diary, invite in
            let writing = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            _ = try await diary.save(writing, at: .now)
            let (isLocked, locked) = AsyncStream.makeStream(of: Void.self)
            let sentAgain = Mutex<Task<Void, any Error>?>(nil)
            let reader = StandIn { words in
                let task = Task {
                    try await diary.postgres.withTransaction(logger: logger) { connection in
                        let lock: PostgresQuery = "SELECT FROM entries WHERE id = \(writing.id) FOR UPDATE"
                        try await connection.query(lock, logger: logger)
                        locked.finish()
                        // By then the sorter is waiting.
                        try await Task.sleep(for: .milliseconds(300))
                        let newBrowser: PostgresQuery = """
                            INSERT INTO sessions SELECT \(SessionToken().hash), user_id, now() FROM entries
                            """
                        try await connection.query(newBrowser, logger: logger)
                    }
                }
                sentAgain.withLock { $0 = task }
                for await _ in isLocked {}
                return try await Self.soup.read(words)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, pickBadge: Self.inOrder)
            #expect(await sorter.processEntry(writing.id) == .saved)
            try await sentAgain.withLock { $0 }?.value
        }
    }

    @Test(arguments: EntryReading.Safety.allCases)
    func onlySomethingCalmBringsABadge(safety: EntryReading.Safety) async throws {
        try await withDiary { diary, invite in
            let reader = StandIn { words in
                var reading = try await Self.soup.read(words)
                if words == "First" { reading.safety = safety }
                return reading
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, pickBadge: Self.inOrder)
            let first = Writing(words: "First", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: .now))
            #expect(await sorter.processEntry(first.id) == .saved)
            let next = Writing(words: "Next", browser: browser)
            _ = try await diary.save(next, at: .now)
            #expect(await sorter.processEntry(next.id) == .saved)

            let badges = try await diary.days(in: browser, at: .now)?.days.first?.entries.map(\.badge?.id)
            switch safety {
            case .allClear: #expect(badges == ["iron", "water"])
            // Then the next ones bring nothing either.
            case .restricting: #expect(badges == [nil, nil])
            default: #expect(badges == [nil, "iron"])
            }
        }
    }

    /// With the rules of `policy/`, as on the live site.
    @Test
    func threeBowlsBringThreeBadges() async throws {
        let reader = StandIn { _ in
            var reading = EntryReading.nothing
            let foods = ["Beef": "beef", "noodle": "noodles", "soup": "broth"]
            reading.meals = [
                .init(
                    dish: "beef noodle soup", dishIsPlural: false,
                    time: .init(day: .notSaid, clock: "", half: .notSaid, part: .notSaid),
                    foods: ["Beef", "noodle", "soup"].map { .init(words: $0, food: foods[$0] ?? "") })
            ]
            return reading
        }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            for _ in 1...3 {
                let reply = try await ming.write("Beef noodle soup", start: Start(), in: client)
                ming.session = ming.session ?? reply.session
            }
            let badges = try await ming.days(in: client)?.first?.entries.map(\.badge?.id)
            #expect(badges == ["iron", "water", "the-route"])
        }
    }

    // MARK: Its question

    @Test
    func aRightAnswerColoursItIn() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            ming.session = try await ming.write("Beef", id: entry, start: Start(), in: client).session
            try await bring("iron", to: entry, config: config)

            // The question comes without a word about its answer.
            let before = try await ming.ask(.get, "/api/days", in: client).text
            #expect(before.contains("How oxygen gets a ride."))
            for word in ["answer", "hint", "lesson", "Lentils do bring iron", "red blood cells"] {
                #expect(!before.contains(word), "\(word)")
            }

            #expect(try await answer("iron", "lentils", for: entry, by: ming, in: client).text.contains("Lentils do"))
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured == nil)
            #expect(try await answer("iron", "beef", for: entry, by: ming, in: client).status == .ok)
            let coloured = try #require(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured)
            #expect(coloured.date == day(of: .now, in: .gmt))
            #expect(coloured.lesson.isEmpty == false && coloured.sources.isEmpty == false)

            // Right once more, it stays the badge of the first day.
            try await run("UPDATE user_badges SET day = '2026-12-24'", config: config)
            #expect(try await answer("iron", "beef", for: entry, by: ming, in: client).status == .ok)
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured?.date == "2026-12-24")
            #expect(try await count("answers", config: config) == 3)

            // Undoing the entry takes the answers with it, but not a badge that is coloured in.
            #expect(try await ming.ask(.delete, "/api/entries/\(entry)", in: client).status == .noContent)
            #expect(try await count("answers", config: config) == 0)
            #expect(try await count("user_badges", config: config) == 1)
        }
    }

    @Test
    func anAnswerNeedsAnEntryThatBroughtThisBadge() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            ming.session = try await ming.write("Beef", id: entry, start: Start(), in: client).session
            #expect(try await answer("iron", "beef", for: entry, by: ming, in: client).status == .notFound)
            try await bring("water", to: entry, config: config)
            #expect(try await answer("iron", "beef", for: entry, by: ming, in: client).status == .notFound)
            #expect(try await answer("iron", "beef", for: UUID(), by: ming, in: client).status == .notFound)
            // In the book nobody has to have a diary, and nothing is saved.
            let inTheBook = #"{"badge": "iron", "choice": "beef"}"#
            #expect(try await ming.ask(.post, "/api/answers", body: inTheBook, in: client).status == .ok)
            #expect(try await count("answers", config: config) == 0)
            #expect(try await count("user_badges", config: config) == 0)
        }
    }

    /// A badge in pencil goes with its entry, and can come again. One that is coloured in can't.
    @Test
    func undoingGivesBackOnlyWhatIsInPencil() async throws {
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: Self.soup, pickBadge: Self.inOrder)
            let first = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: .now))
            var last = first
            for (isRight, badge) in [(false, "iron"), (true, "iron"), (false, "water")] {
                #expect(await sorter.processEntry(last.id) == .saved)
                let entries = try await diary.days(in: browser, at: .now)?.days.first?.entries
                #expect(entries?.map(\.badge?.id) == [badge])
                let answer = Answer(entry: last.id, badge: badge, choice: "beef", isRight: isRight)
                #expect(try await diary.save(answer, in: browser, at: .now))
                #expect(try await diary.undo(last.id, in: browser, at: .now))
                last = Writing(words: "Soup", browser: browser)
                _ = try await diary.save(last, at: .now)
            }
        }
    }

    @Test
    func whileBadgesAreStoppedNoneShows() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            ming.session = try await ming.write("Beef", id: entry, start: Start(), in: client).session
            try await bring("iron", to: entry, config: config)
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.id == "iron")
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            #expect(try await ming.days(in: client)?.first?.entries.map(\.badge) == [nil])
        }
    }

    // MARK: Helpers

    private func answer(
        _ badge: String, _ choice: String, for entry: UUID, by browser: Browser,
        in client: any TestClientProtocol
    ) async throws -> Reply {
        let body = #"{"badge": "\#(badge)", "choice": "\#(choice)", "entry": "\#(entry)"}"#
        return try await browser.ask(.post, "/api/answers", body: body, in: client)
    }
}

/// Lets an entry bring a badge, without asking the rules.
func bring(_ badge: String, to entry: UUID, config: ConfigReader) async throws {
    try await run("UPDATE entries SET badge = \(badge) WHERE id = \(entry)", config: config)
}

func run(_ query: PostgresQuery, config: ConfigReader) async throws {
    try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
        _ = try await postgres.query(query, logger: Logger(label: "tests"))
    }
}
