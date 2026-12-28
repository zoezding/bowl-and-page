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
            .first { !facts.cameUp.contains($0) }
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
                    words: "🍜 Leftover soup with zebra, then canned beef. So full, and it's good for you",
                    browser: browser, invite: invite, tickedIn: .gmt)
                let saved = try await diary.save(writing, at: .now)
                browser = try browser ?? newBrowser(saved)
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            let facts = asked.withLock { $0 }
            #expect(facts.map(\.meals) == Array(repeating: [["broth", nil], ["beef"]], count: 2))
            #expect(facts.map { $0.feelings.map(\.kind) } == [["full"], ["full"]])
            #expect(facts.map(\.wrote) == [[.leftovers], [.leftovers]])
            #expect(facts.map(\.kept) == Array(repeating: ["beef": .canned], count: 2))
            #expect(facts.map(\.claims.count) == [1, 1])
            #expect(facts.map(\.cameUp) == [[], ["iron"]])
            #expect(facts.map(\.coloured) == [[], []])

            // The badge flies out of the word that brought it.
            let entries = try await diary.days(in: try #require(browser), at: .now)?.days.first?.entries
            let place = EntryBadge.Place(start: 41, length: 4)
            #expect(entries?.map(\.badge?.id) == ["iron", "water"])
            #expect(entries?.map(\.badge?.broughtBy) == [place, place])
        }
    }

    /// What else they ate that day, how long ago they ate, and whether it was only a walk.
    @Test
    func theRulesHearAboutTheRestOfTheDay() async throws {
        let time = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            reading.inEnglish = words != "散步"
            for (word, food) in [("Lentils", "lentils"), ("Toast", "bread")] where words.contains(word) {
                reading.meals = [
                    .init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: word, food: food)])
                ]
            }
            if reading.meals.isEmpty || words.contains("ran") {
                // "Toast, then ran": it belongs to that meal. "Ran, then Toast": it doesn't.
                let meal = words.hasPrefix("Toast") ? 1 : 0
                reading.feelings = [.init(words: words, kind: .moved, meal: meal, time: time)]
            }
            return reading
        }
        let asked = Mutex<[EntryFacts]>([])
        let noon = try Date("2026-12-20T12:00:00Z", strategy: .iso8601)
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader) { facts in
                asked.withLock { $0.append(facts) }
                return nil
            }
            var ming: SessionToken?
            func write(_ words: String, after minutes: Double, movedTo change: EntryChange? = nil) async throws {
                let writing = Writing(words: words, browser: ming, invite: invite, tickedIn: .gmt)
                let written = noon.addingTimeInterval(minutes * 60)
                let saved = try await diary.save(writing, at: written)
                ming = try ming ?? newBrowser(saved)
                if let change, let ming {
                    _ = try await diary.edit(writing.id, making: change, in: ming, at: written)
                }
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            func heard() throws -> String {
                let facts = try #require(asked.withLock { $0.last })
                #expect(facts.cameUp == [] && facts.coloured == [])
                let feelings = facts.feelings.map { feeling in
                    let minutes = feeling.minutesAfterAMeal.map { " \($0)" } ?? ""
                    return feeling.kind + (feeling.isLight ? " light" : "") + minutes
                }
                return (facts.sameDay.sorted() + feelings).joined(separator: ", ")
            }
            // What someone else ate is nobody's business, and neither are their badges.
            try await write("Toast", after: 20)
            try await diary.postgres.query("UPDATE entries SET badge = 'grain-foods'", logger: diary.logger)
            _ = try await diary.colour("water", in: try #require(ming), from: .gmt, at: noon)
            ming = nil

            try await write("Went for a walk", after: -30)
            #expect(try heard() == "moved light")
            try await write("Lentils", after: 0)
            #expect(try heard() == "")
            try await write("Went for a walk", after: 50)
            #expect(try heard() == "moved light 50")
            try await write("ran 5 km", after: 200)
            #expect(try heard() == "moved 200")
            // Their words know better than the diary.
            try await write("A walk after a late dinner", after: 210)
            #expect(try heard() == "moved light 0")
            // In a language we can't look into, it may have been one.
            try await write("散步", after: 215)
            #expect(try heard() == "moved light 215")
            try await write("Toast, then ran", after: 230)
            #expect(try heard() == "lentils, moved 0")
            try await write("First ran, then Toast", after: 240)
            #expect(try heard() == "bread, lentils, moved 10")
            // Their own time counts, and not when they wrote it.
            let earlier = EntryChange(time: .init(day: "2026-12-20", minutes: 12 * 60 + 25))
            try await write("Went for a walk", after: 300, movedTo: earlier)
            #expect(try heard() == "moved light 25")
            try await write("Toast", after: 24 * 60)
            #expect(try heard() == "")
        }
    }

    /// "2% milk" is only the name of a food.
    @Test
    func theRulesHearAboutAPercentage() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            reading.claims = [.init(words: words, food: "unknown", saysAvoid: false, aboutDieting: false)]
            return reading
        }
        let asked = Mutex<[Bool]>([])
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader) { facts in
                asked.withLock { $0 += facts.claims.map(\.hasPercentage) }
                return nil
            }
            for (words, hasOne) in [
                ("Bacon raises the risk by 18%", true), ("18% more risk", true), ("Fifty percent less", true),
                ("2% milk makes it 5% worse", true), ("2% milk is better", false), ("100 per cent juice is fine", false),
                ("Half of everyone", false), ("Wine is good for percentiles", false),
            ] {
                let writing = Writing(words: words, invite: invite, tickedIn: .gmt)
                _ = try await diary.save(writing, at: .now)
                #expect(await sorter.processEntry(writing.id) == .saved)
                #expect(asked.withLock { $0.last } == hasOne, "\(words)")
            }
        }
    }

    @Test(arguments: [
        ("Leftover curry from Sunday", ["leftovers"]), ("the left-overs", ["leftovers"]),
        ("Made a big pot of chili", ["leftovers"]), ("Cooked a batch of rice", ["leftovers"]),
        ("Made a pot of tea", []), ("A large pot of coffee", []), ("Hot pot", []), ("Turned left, over there", []),
        ("Whole wheat toast", ["whole wheat"]), ("Whole-wheat pasta with multigrain bread", ["whole wheat", "multigrain"]),
        ("Whole grain bread", []), ("Jam, no sugar added", ["no added sugar"]), ("No added sugars!", ["no added sugar"]),
        ("Added sugar", []), ("Acai, a superfood", ["superfood"]), ("super good food", []),
        ("Ingredients: oats, honey, salt", ["ingredients"]), ("Bought the ingredients, then cooked", []),
        ("Granola bar: oats, sugars (honey, cane sugar), almonds", ["ingredients"]),
        ("Lunch: rice, eggs, spinach", []), ("Tea with two sugars (honey, too)", []),
        ("昨天的剩菜", []),
    ])
    func findsTheFewWords(words: String, found: [String]) {
        #expect(Set(EntryFacts.wrote(in: words).map(\.rawValue)) == Set(found))
    }

    @Test(arguments: [
        ("🍜 Frozen peas and rice", "peas", "green-peas", "frozen"), ("frozen green peas", "green peas", "green-peas", "frozen"),
        ("Canned tuna", "Canned tuna", "tuna", "canned"), ("A tin of tuna", "tuna", "tuna", "canned"),
        ("Dried black beans", "beans", "beans", "dried"), ("Rice and a can of black beans", "beans", "beans", "canned"),
        ("Frozen pizza and peas", "peas", "green-peas", nil), ("Peas, then something frozen", "Peas", "green-peas", nil),
    ])
    func knowsWhatWasFrozenOrCanned(words: String, food: String, id: String, kept: String?) throws {
        let time = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        var reading = EntryReading.nothing
        reading.meals = [.init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: food, food: id)])]
        let found = reading.checked(against: words, writtenAt: .now, in: .gmt)
        #expect(EntryFacts.kept(in: found, words).mapValues(\.rawValue) == kept.map { [id: $0] } ?? [:])
    }

    /// When everything that fits has come up, one in pencil comes again, with a question they haven't had.
    @Test(arguments: [true, false])
    func aBadgeCanComeBack(isAnsweredInToday: Bool) async throws {
        try await withSite(reader: Self.soup) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID(), UUID()]
            ming.session = try await ming.write("Soup with beef", id: ids[0], start: Start(), in: client).session
            _ = try await ming.write("More soup", id: ids[1], in: client)
            _ = try await ming.write("A walk", id: ids[2], in: client)
            for id in ids[..<2] { try await bring("fibre", by: "broth", to: id, config: config) }
            try await bring("the-route", to: ids[2], config: config)
            let browser = ming
            func questions() async throws -> [String?] {
                try await browser.days(in: client)?.first?.entries.map(\.badge?.question.id) ?? []
            }
            func skip(_ question: String, for entry: UUID) async throws {
                let skip = #"{"badge": "fibre", "question": "\#(question)", "entry": "\#(entry)"}"#
                #expect(try await browser.ask(.post, "/api/answers", body: skip, in: client).status == .ok)
            }
            #expect(try await questions() == ["fibre-book", "fibre-book", "the-route-book"])
            try await skip("fibre-book", for: ids[0])
            #expect(try await questions() == ["fibre-1", "fibre-1", "the-route-book"])
            try await skip("fibre-1", for: ids[1])
            #expect(try await questions() == ["fibre-2", "fibre-2", "the-route-book"])

            // The book names the latest, and only once.
            let day = try #require(try await ming.days(in: client)?.first?.date)
            let waiting = try await ming.stickers(in: client).waiting
            #expect(waiting.map(\.id) == ["the-route", "fibre"])
            #expect(waiting.last?.meal == .init(date: day, name: "soup"))
            if isAnsweredInToday {
                _ = try await answer("fibre", "beans", to: "fibre-book", for: ids[0], by: ming, in: client)
            } else {
                _ = try await ming.answerInTheBook("fibre", "beans", in: client)
            }
            let after = try await ming.fromTheBook(in: client)
            #expect(after.waiting.map(\.id) == ["the-route"])
            let words = isAnsweredInToday ? "Soup with beef" : "More soup"
            #expect(after.coloured.map(\.id) == ["meat", "fibre"])
            #expect(after.coloured.last?.broughtBy == .init(date: day, words: words))
            // In colour it is the same badge everywhere.
            let entries = try await ming.days(in: client)?.first?.entries
            #expect(entries?.map { $0.badge?.coloured != nil } == [true, true, false])
        }
    }

    /// When a badge comes back, the words of the new entry are a new question.
    @Test
    func everyEntryAsksAboutItsOwnWords() async throws {
        try await withSite(reader: Self.soup) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID()]
            ming.session = try await ming.write("Soup with beef", id: ids[0], start: Start(), in: client).session
            _ = try await ming.write("Soup with beef", id: ids[1], in: client)
            let beef = Question.Choice(words: "beef", startsAt: 10, isRight: true)
            let own = Question(id: "iron-own", text: "Which one?", choices: [beef])
            for id in ids {
                try await bring("iron", to: id, config: config)
                try await run("UPDATE entries SET own_question = \(own) WHERE id = \(id)", config: config)
            }
            let browser = ming
            func badges() async throws -> [DiaryDay.Badge?] {
                try await browser.days(in: client)?.first?.entries.map(\.badge) ?? []
            }
            #expect(try await badges().map(\.?.question.id) == ["iron-own", "iron-own"])
            let skip = #"{"badge": "iron", "question": "iron-own", "entry": "\#(ids[0])"}"#
            #expect(try await ming.ask(.post, "/api/answers", body: skip, in: client).status == .ok)
            #expect(try await badges().map(\.?.question.id) == ["iron-1", "iron-own"])

            // The word they learned stands in the sentence they tapped, and not in the other one.
            _ = try await answer("iron", "beef", to: "iron-own", for: ids[1], by: ming, in: client)
            #expect(try await badges().map { $0?.coloured != nil } == [true, true])
            #expect(try await badges().map { $0?.coloured?.learned } == [nil, .init(start: 10, length: 4)])
        }
    }

    @Test
    func theQuestionAboutTheseWordsIsNewEveryTime() throws {
        let handlers = try Handlers.forTests()
        let own = Question(id: "iron-own", text: "Which one?", choices: [])
        func next(_ answers: [EntryBadge.Given], own: Question? = own) -> String? {
            handlers.asked(EntryBadge(id: "iron", ownQuestion: own, answers: answers), healthNotes: [])?.question.id
        }
        let before = ["iron-own", "iron-1"].map {
            EntryBadge.Given(question: $0, choice: nil, isRight: false, isElsewhere: true)
        }
        #expect(next(before) == "iron-own")
        #expect(next(before, own: nil) == "iron-2")
        let here = EntryBadge.Given(question: "iron-own", choice: "egg", isRight: false)
        #expect(next(before + [here]) == "iron-2")
        #expect(next([here]) == "iron-1")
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
            // Where they are, and not in UTC, where it can be tomorrow already.
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            #expect(coloured.date == day(of: .now, in: toronto))
            #expect(coloured.lesson.isEmpty == false && coloured.sources.isEmpty == false)

            // Right once more, it stays the badge of the first day.
            try await run("UPDATE user_badges SET day = '2026-12-24'", config: config)
            #expect(try await answer("iron", "beef", for: entry, by: ming, in: client).status == .ok)
            #expect(try await ming.days(in: client)?.first?.entries.first?.badge?.coloured?.date == "2026-12-24")
            #expect(try await count("answers", config: config) == 3)

            // Undoing the entry takes the answers with it, but not a badge that is coloured in.
            #expect(try await ming.ask(.delete, "/api/entries/\(entry)", in: client).status == .noContent)
            #expect(try await count("answers", config: config) == 0)
            #expect(try await count("user_badges WHERE badge = 'iron'", config: config) == 1)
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
            #expect(try await count("user_badges WHERE kind = 'knowledge'", config: config) == 0)
            // In the book it needs no entry. Then the badge is saved, but not what they chose.
            let inTheBook = #"{"badge": "iron", "choice": "beef"}"#
            #expect(try await ming.ask(.post, "/api/answers", body: inTheBook, in: client).status == .ok)
            #expect(try await count("answers", config: config) == 0)
            #expect(try await count("user_badges WHERE kind = 'knowledge'", config: config) == 1)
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

/// Lets an entry bring a badge, whatever the rules said, with the question of the book.
func bring(_ badge: String, by food: String? = nil, to entry: UUID, config: ConfigReader) async throws {
    try await run(
        "UPDATE entries SET badge = \(badge), badge_food = \(food), own_question = NULL WHERE id = \(entry)",
        config: config)
}

func run(_ query: PostgresQuery, config: ConfigReader) async throws {
    try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
        _ = try await postgres.query(query, logger: Logger(label: "tests"))
    }
}
