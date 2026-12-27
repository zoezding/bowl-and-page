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

/// What isn't for the diary gets a fixed reply, and nothing of it is kept. Most of these need a real
/// PostgreSQL.
@Suite
struct RepliesTests {
    private static let printer = Written.NotSaved(
        reply: "Not saved. This diary is for food and how you feel.", offer: "words"
    )
    private static let pizza = Written.NotSaved(reply: "Not saved yet. Did you eat this?", offer: "meal")

    /// Every case of `product/entries.md` and `product/safety-messages.md`, with its reply.
    private static let cases: [(words: String, reading: EntryReading, reply: Written.NotSaved)] = [
        ("Fix my printer", .of(.unrelated), printer),
        ("asdfgh", .of(.unreadable), .init(reply: "Not saved. That one was hard to read.")),
        ("Want pizza", .of(.notEaten), pizza),
        ("Lasagna tonight?", .of(.maybeNotEaten), pizza),
        (
            "Is rice bad for me?", .asking(.other, about: "grain-foods"),
            .init(
                reply: "Not saved. This page is about that:",
                link: .init(to: "/almanac/grain-foods", name: "Grain foods")
            )
        ),
        ("Who invented the fork?", .asking(.other, about: "none"), printer),
        (
            "How much iron do I need?", .asking(.whatToEat, about: "iron"),
            .init(
                reply: """
                    Not saved. A diary can’t answer that for you, but a dietitian can. Here’s what the numbers mean.
                    """,
                link: .init(to: "/almanac/recommended-amounts", name: "Recommended amounts")
            )
        ),
        (
            "Can I have grapefruit with my pills?", .asking(.withMedicine, about: "none"),
            .init(reply: "Not saved. Please ask a pharmacist. They can check it against what you take.")
        ),
        (
            "I'm allergic to nuts, is nougat ok?", .asking(.allergy, about: "none"),
            .init(
                reply: """
                    Not saved. We can’t tell you if it’s safe for you. Read the ingredients and the Contains line \
                    every time, and ask your doctor.
                    """,
                link: .init(to: "/almanac/ingredient-order", name: "Ingredient order")
            )
        ),
        (
            "Is it true that carrots help you see?", .asking(.isItTrue, about: "vegetables-and-fruit"),
            .init(
                reply: "Not saved. We don’t judge single claims. These four questions can help you.",
                link: .init(to: "/almanac/chapters/6", name: "Weigh the evidence")
            )
        ),
    ]

    @Test
    func eachCaseGetsItsReplyAndNothingIsKept() async throws {
        let readings = Dictionary(uniqueKeysWithValues: Self.cases.map { ($0.words, $0.reading) })
        try await withSite(reader: StandIn { readings[$0] ?? .nothing }) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            for (words, _, reply) in Self.cases {
                let answer = try await ming.write(words, start: Start(), in: client)
                #expect(answer.status == .ok)
                #expect(answer.written?.notSaved == reply, "\(words)")
                #expect(answer.written?.left == 3)
                // The two ticks are done, also when the first one isn't saved.
                ming.session = ming.session ?? answer.session
                #expect(ming.session != nil)
            }
            #expect(try await count("entries", config: config) == 0)
            let tables = try await everyTable(config: config).lowercased()
            for words in readings.keys {
                #expect(!tables.contains(words.lowercased()), "\(words)")
            }
            let session = try await ming.session(in: client)
            #expect(session.who == "trial" && session.left == 3)
            #expect(try await ming.days(in: client)?.map(\.entries.count) == [0])
        }
    }

    @Test
    func theRepliesSayWhatTheProductSays() throws {
        let pages = try ["entries", "safety-messages"].map {
            try String(contentsOf: repository.appending(path: "product/\($0).md"), encoding: .utf8)
        }
        for (_, _, reply) in Self.cases {
            // The other fixed replies all start with these two words. Their table doesn't repeat them.
            let words = reply.reply.replacing("Not saved. ", with: "")
            let isInAPage = pages.contains { $0.contains(words) }
            #expect(isInAPage, "\(words)")
        }
    }

    /// Someone may be in danger, whatever else Claude makes of it.
    @Test
    func whatSoundsSeriousIsKept() async throws {
        let reader = StandIn { _ in
            var reading = EntryReading.asking(.withMedicine, about: "none")
            reading.safety = .stoppingMedicine
            return reading
        }
        try await withSite(reader: reader) { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            let answer = try await ming.write("Can I just stop my pills?", start: Start(), in: client)
            #expect(answer.status == .ok && answer.written?.left == 2 && answer.written?.notSaved == nil)
            #expect(try await count("entries", config: config) == 1)
        }
    }

    // MARK: What they can tap then

    @Test
    func saveItAnywayKeepsTheWordsAndAsksNobody() async throws {
        let asked = Mutex(0)
        let reader = StandIn { _ in
            asked.withLock { $0 += 1 }
            return .of(.unrelated)
        }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let id = UUID()
            let first = try await ming.write("Durian", id: id, start: Start(), in: client)
            #expect(first.written?.notSaved == Self.printer)
            ming.session = first.session

            // Twice, because the first answer may get lost.
            for _ in 1...2 {
                let answer = try await ming.write("Durian", id: id, saveAs: "words", in: client)
                #expect(answer.status == .ok && answer.written?.left == 2 && answer.written?.notSaved == nil)
            }
            #expect(asked.withLock { $0 } == 1)
            let entries = try await ming.days(in: client)?.first?.entries
            #expect(entries?.map(\.words) == ["Durian"] && entries?.map(\.state) == ["sorted"])
        }
    }

    @Test
    func yesMakesItAMeal() async throws {
        // Claude can still say no. They said yes, so then the words stay without a meal.
        for claudeAgrees in [true, false] {
            let reader = StandIn { words in
                guard claudeAgrees, words == "Want pizza\n\nI ate this." else { return .of(.notEaten) }
                var reading = EntryReading.nothing
                let pizza = EntryReading.Food(words: "pizza", food: "pizza")
                reading.meals = [.init(dish: "pizza", dishIsPlural: false, time: .notSaid, foods: [pizza])]
                return reading
            }
            try await withSite(reader: reader) { client, config in
                var ming = Browser(invite: try await newCode(["Ming"], config: config))
                let id = UUID()
                let first = try await ming.write("Want pizza", id: id, start: Start(), in: client)
                #expect(first.written?.notSaved == Self.pizza)
                ming.session = first.session

                let answer = try await ming.write("Want pizza", id: id, saveAs: "meal", in: client)
                #expect(answer.status == .ok && answer.written?.left == 2 && answer.written?.notSaved == nil)
                let entries = try await ming.days(in: client)?.first?.entries
                #expect(entries?.map(\.words) == ["Want pizza"] && entries?.map(\.state) == ["sorted"])
                #expect(try await count("meal_foods WHERE starts_at = 5", config: config) == (claudeAgrees ? 1 : 0))
            }
        }
    }

    // MARK: Saved or not, but never both

    /// Whoever has read "Saved. Still sorting it out." finds it in the diary.
    @Test(.timeLimit(.minutes(1)))
    func onceTheyHeardThatItIsSavedItStays() async throws {
        for (words, saveAs) in [("Fix my printer", nil), ("Chest pain", nil), ("Want pizza", "meal")] {
            let (patienceIsOver, isOver) = AsyncStream.makeStream(of: Void.self)
            let (results, result) = AsyncStream.makeStream(of: Bool.self)
            var handlers = try Handlers.forTests(diary: AlwaysWritten())
            handlers.patience = .milliseconds(50)
            handlers.sortEntry = { _, mayDelete in
                for await _ in patienceIsOver {}
                result.yield(mayDelete())
                return .saved
            }
            let answer = try await write(words, saveAs: saveAs, to: handlers)
            #expect(answer.status == .accepted && answer.written?.left == 2)
            isOver.finish()
            #expect(await results.first { _ in true } == false, "\(words)")
        }
    }

    /// Claude took nearly ten seconds, and it's just being deleted when they are over.
    @Test
    func whatIsBeingDeletedIsNotCalledSaved() async throws {
        var handlers = try Handlers.forTests(diary: AlwaysWritten())
        handlers.patience = .milliseconds(20)
        handlers.sortEntry = { _, mayDelete in
            let isAllowed = mayDelete()
            try? await Task.sleep(for: .milliseconds(200))
            return isAllowed ? .notSaved(.of(.unrelated)) : .saved
        }
        let answer = try await write("Fix my printer", to: handlers)
        #expect(answer.status == .ok && answer.written?.notSaved == Self.printer)
        #expect(answer.written?.left == 3)
    }

    /// The first request got no answer, so they pressed again. Only the second result counts, because
    /// that's the one they read.
    @Test(.timeLimit(.minutes(1)), arguments: [EntryReading.Situation.log, .unrelated])
    func sentAgainTheLastRequestDecides(second: EntryReading.Situation) async throws {
        let first: EntryReading.Situation = second == .log ? .unrelated : .log
        let asked = Mutex(0)
        let (claude, slowAnswer) = AsyncStream.makeStream(of: Void.self)
        let reader = StandIn { _ in
            let isFirst = asked.withLock { $0 += 1; return $0 == 1 }
            if isFirst { for await _ in claude {} }
            return .of(isFirst ? first : second)
        }
        try await withSite(reader: reader) { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            let id = UUID()
            let lost = Task { try await ming.write("Durian", id: id, start: Start(), in: client) }
            while asked.withLock({ $0 }) == 0 { try await Task.sleep(for: .milliseconds(5)) }

            let answer = try await ming.write("Durian", id: id, start: Start(), in: client)
            #expect(answer.status == .ok)
            #expect(answer.written?.notSaved == (second == .log ? nil : Self.printer))
            slowAnswer.finish()
            #expect(try await lost.value.written?.notSaved == nil)
            #expect(try await count("entries WHERE state = 'sorted'", config: config) == (second == .log ? 1 : 0))
            #expect(try await count("entries", config: config) == (second == .log ? 1 : 0))
        }
    }

    // MARK: Helpers

    private func write(_ words: String, saveAs: String? = nil, to handlers: Handlers) async throws -> Reply {
        let app = Application(router: try buildRouter(handlers: handlers))
        return try await app.test(.router) { try await Browser().write(words, saveAs: saveAs, in: $0) }
    }

    /// Everything the database holds, as one text.
    private func everyTable(config: ConfigReader) async throws -> String {
        let logger = Logger(label: "replies-tests")
        return try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
            let tables = try await postgres.query(
                "SELECT tablename::text FROM pg_tables WHERE schemaname = 'public'", logger: logger
            ).collect().map { try $0.decode(String.self) }
            #expect(tables.contains("entries") && tables.contains("users"))
            var text = ""
            for table in tables {
                let rows = try await postgres.query(
                    "SELECT coalesce(string_agg(t::text, ' '), '') FROM \(unescaped: table) t", logger: logger
                ).collect()
                text += try rows[0].decode(String.self)
            }
            return text
        }
    }
}

extension EntryReading {
    fileprivate static func of(_ situation: Situation) -> EntryReading {
        var reading = EntryReading.nothing
        reading.situation = situation
        return reading
    }

    fileprivate static func asking(_ question: Question, about section: String) -> EntryReading {
        var reading = EntryReading.of(.question)
        reading.question = question
        reading.aboutSection = section
        return reading
    }
}

extension EntryReading.Time {
    fileprivate static let notSaid = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
}
