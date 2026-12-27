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
            #expect(entries?.map(\.badge?.id) == ["iron", "water"])
            #expect(entries?.map(\.badge?.broughtBy) == [place, place])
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

    /// They tap the beef in their own sentence.
    @Test
    func aRightAnswerInTheirOwnWords() async throws {
        try await withSoup { ming, entry, client, config in
            let badge = try #require(try await ming.days(in: client)?.first?.entries.first?.badge)
            #expect(badge.id == "iron")
            #expect(badge.question.id == "iron-own")
            #expect(badge.question.text == "In your beef noodle soup, most of the iron came from the ____.")
            // The noodles have a little, and the others are in the soup.
            #expect(
                badge.question.choices == [
                    .init(word: "Beef", place: .init(start: 2, length: 4)),
                    .init(word: "egg", place: .init(start: 27, length: 3)),
                ])
            let all = try await ming.ask(.get, "/api/days", in: client).text
            for word in ["isRight", "says", "Look for one of those"] { #expect(!all.contains(word), "\(word)") }

            let wrong = try await answer("iron", "egg", to: "iron-own", for: entry, by: ming, in: client)
            #expect(wrong.text.contains("Look for one of those."))
            let right = try await answer("iron", "Beef", to: "iron-own", for: entry, by: ming, in: client)
            #expect(right.text.contains("red blood cells"))
            let coloured = try await ming.days(in: client)?.first?.entries.first?.badge?.coloured
            #expect(coloured?.learned == .init(start: 2, length: 4))
        }
    }

    /// Whoever chose wrong, or skipped the question, gets another one the next time.
    @Test
    func theNextTimeThereIsAnotherQuestion() async throws {
        try await withSoup { ming, entry, client, config in
            func question() async throws -> String? {
                try await ming.days(in: client)?.first?.entries.first?.badge?.question.id
            }
            #expect(try await question() == "iron-own")
            _ = try await answer("iron", "egg", to: "iron-own", for: entry, by: ming, in: client)
            #expect(try await question() == "iron-1")

            let skip = #"{"badge": "iron", "question": "iron-1", "entry": "\#(entry)"}"#
            let skipped = try await ming.ask(.post, "/api/answers", body: skip, in: client)
            #expect(skipped.status == .ok && skipped.text.contains("false") && !skipped.text.contains("hint"))
            #expect(try await question() == "iron-2")

            // Someone may still have the page open with the one from before.
            _ = try await answer("iron", "Beef", to: "iron-own", for: entry, by: ming, in: client)
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured != nil)
            // Answering again starts over.
            #expect(try await question() == "iron-own")
            #expect(try await count("answers", config: config) == 3)
        }
    }

    @Test
    func onlyTheBookAsksAfterAHealthNote() async throws {
        try await withSoup { ming, entry, client, config in
            _ = try await answer("iron", "Beef", to: "iron-own", for: entry, by: ming, in: client)
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured?.learned != nil)
            #expect(try await ming.write("Pregnant, and had toast", in: client).status == .ok)
            let badge = try await ming.days(in: client)?.first?.entries.first?.badge
            #expect(badge?.question.id == "iron-book")
            #expect(badge?.coloured?.learned == nil)
        }
    }

    @Test
    func anEntryThatIsNotInEnglishGetsButtons() async throws {
        try await withSoup(inEnglish: false) { ming, _, client, _ in
            let question = try await ming.days(in: client)?.first?.entries.first?.badge?.question
            #expect(question?.id == "iron-book")
            #expect(question?.choices == [.init(word: "beef"), .init(word: "lentils")])
        }
    }

    /// Each of the three is right, and what it says takes the place of the lesson.
    @Test
    func linkOrCauseAsksAboutTheirClaim() async throws {
        let reader = StandIn { _ in
            var reading = EntryReading.nothing
            reading.claims = [
                .init(words: "green tea helps you live longer", food: "tea", saysAvoid: false, aboutDieting: false)
            ]
            return reading
        }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            let words = "Read that green tea helps you live longer"
            ming.session = try await ming.write(words, id: entry, start: Start(), in: client).session
            let question = try await ming.days(in: client)?.first?.entries.first?.badge?.question
            #expect(question?.id == "link-or-cause-own")
            #expect(question?.text == "People who often have green tea may also ____.")
            #expect(question?.choices.map(\.word) == ["move more", "smoke less", "have more money"])

            let reply = try await answer(
                "link-or-cause", "smoke less", to: "link-or-cause-own", for: entry, by: ming, in: client)
            #expect(reply.text.contains("The green tea could be the reason"))
            let coloured = try await ming.days(in: client)?.first?.entries.first?.badge?.coloured
            #expect(coloured?.lesson.count == 1)
            #expect(coloured?.lesson.first?.contains("The green tea could be the reason") == true)
        }
    }

    @Test
    func refusesAnAnswerToAnotherQuestion() async throws {
        try await withSoup { ming, entry, client, config in
            for (question, choice) in [
                ("iron-own", "noodle"), ("iron-own", "lentils"), ("iron-book", "egg"), ("water-1", "beef"),
                ("water-own", "Beef"), ("zebra", "beef"),
            ] {
                let reply = try await answer("iron", choice, to: question, for: entry, by: ming, in: client)
                #expect(reply.status == .unprocessableContent, "\(question) \(choice)")
            }
            #expect(try await count("answers", config: config) == 0)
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
            #expect(try await count("user_badges", config: config) == 0)
            // In the book it needs no entry. Then the badge is saved, but not what they chose.
            let inTheBook = #"{"badge": "iron", "choice": "beef"}"#
            #expect(try await ming.ask(.post, "/api/answers", body: inTheBook, in: client).status == .ok)
            #expect(try await count("answers", config: config) == 0)
            #expect(try await count("user_badges", config: config) == 1)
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
                let answer = Answer(
                    entry: last.id, badge: badge, question: "\(badge)-book", choice: "beef", isRight: isRight)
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

    /// Someone who wrote about a bowl of soup, with the rules of `policy/`. It brings Iron. An entry with
    /// "pregnant" in it says so, and has no meal.
    private func withSoup(
        inEnglish: Bool = true,
        _ test: @Sendable (Browser, UUID, any TestClientProtocol, ConfigReader) async throws -> Void
    ) async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            reading.inEnglish = inEnglish
            if words.contains("Pregnant") {
                reading.healthNotes = [.pregnancy]
                return reading
            }
            let foods = [("Beef", "beef"), ("noodle", "noodles"), ("soup", "broth"), ("egg", "egg")]
            reading.meals = [
                .init(
                    dish: "Beef noodle soup", dishIsPlural: false,
                    time: .init(day: .notSaid, clock: "", half: .notSaid, part: .notSaid),
                    foods: foods.map { .init(words: $0.0, food: $0.1) })
            ]
            return reading
        }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            let words = "🍜Beef noodle soup with an egg"
            ming.session = try await ming.write(words, id: entry, start: Start(), in: client).session
            try await test(ming, entry, client, config)
        }
    }

    private func answer(
        _ badge: String, _ choice: String, to question: String? = nil, for entry: UUID, by browser: Browser,
        in client: any TestClientProtocol
    ) async throws -> Reply {
        let named = question.map { #""question": "\#($0)", "# } ?? ""
        let body = #"{"badge": "\#(badge)", \#(named)"choice": "\#(choice)", "entry": "\#(entry)"}"#
        return try await browser.ask(.post, "/api/answers", body: body, in: client)
    }
}

/// Lets an entry bring a badge, without asking the rules.
func bring(_ badge: String, by food: String? = nil, to entry: UUID, config: ConfigReader) async throws {
    try await run("UPDATE entries SET badge = \(badge), badge_food = \(food) WHERE id = \(entry)", config: config)
}

func run(_ query: PostgresQuery, config: ConfigReader) async throws {
    try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
        _ = try await postgres.query(query, logger: Logger(label: "tests"))
    }
}
