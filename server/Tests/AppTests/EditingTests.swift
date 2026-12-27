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

/// They change what an entry says, or when it was. These need a real PostgreSQL.
@Suite
struct EditingTests {
    private let logger = Logger(label: "editing-tests")

    /// Finds one of everything in each entry, under its words.
    private static let oneOfEach = StandIn { words in
        var reading = EntryReading.nothing
        reading.healthNotes = [.diabetes]
        reading.meals = [
            .init(dish: words, dishIsPlural: false, time: at(""), foods: [.init(words: words, food: "bread")])
        ]
        reading.feelings = [.init(words: words, kind: .full, meal: 1, time: at(""))]
        reading.claims = [.init(words: words, food: "bread", saysAvoid: false, aboutDieting: false)]
        return reading
    }

    // MARK: Words

    @Test
    func newWordsReplaceWhatClaudeFoundAndTheOldOnesStay() async throws {
        try await withSite(reader: Self.oneOfEach) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = UUID()
            ming.session = try await ming.write("Toast", id: toast, start: Start(), in: client).session
            _ = try await ming.write("Bagel", in: client)
            func words() async throws -> [String] {
                try await all("SELECT concat_ws(' ', words, edited_words, state) FROM entries ORDER BY written_at", config)
            }

            let edit = try await ming.ask(.patch, "/api/entries/\(toast)", body: #"{"words": "Pita"}"#, in: client)
            #expect(edit.status == .noContent)
            let entries = try await ming.days(in: client)?.first?.entries
            #expect(entries?.map(\.words) == ["Pita", "Bagel"])
            #expect(entries?.map(\.foods) == [["bread"], ["bread"]])
            #expect(try await words() == ["Toast Pita sorted", "Bagel sorted"])
            #expect(try await all("SELECT dish FROM meals ORDER BY dish", config) == ["Bagel", "Pita"])
            for table in ["meal_foods", "feelings", "claims", "health_notes"] {
                #expect(try await count(table, config: config) == 2, "\(table)")
            }

            // The browser sends the first version once more, because an answer got lost on the way.
            #expect(try await ming.write("Toast", id: toast, in: client).status == .ok)
            #expect(try await words() == ["Toast Pita sorted", "Bagel sorted"])
            _ = try await ming.ask(.patch, "/api/entries/\(toast)", body: #"{"words": "Toast"}"#, in: client)
            #expect(try await words() == ["Toast sorted", "Bagel sorted"])
        }
    }

    @Test
    func anAnswerAboutTheOldWordsComesTooLate() async throws {
        try await withDiary { diary, invite in
            let writing = Writing(words: "Toast", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(writing, at: .now))
            let reader = StandIn { words in
                if words == "Toast" {
                    let change = EntryChange(words: "Pita")
                    #expect(try await diary.edit(writing.id, making: change, in: browser, at: .now) == false)
                }
                return try await Self.oneOfEach.read(words)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(writing.id) == .waits)
            #expect(await sorter.processEntry(writing.id) == .saved)
            let dishes = try await diary.postgres.query("SELECT dish FROM meals", logger: logger)
                .collect().map { try $0.decode(String.self) }
            #expect(dishes == ["Pita"])
        }
    }

    /// "Leftovers" bring nothing. Once they say what was in it, there is one more chance, and only one.
    @Test
    func whatWasInItCanStillBringABadge() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            let foods = words.contains("beef") ? [EntryReading.Food(words: "beef", food: "beef")] : []
            reading.meals = [.init(dish: "leftovers", dishIsPlural: true, time: at(""), foods: foods)]
            return reading
        }
        let picked = Mutex(0)
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader) { facts in
                guard facts.meals == [["beef"]] else { return nil }
                return BroughtBadge(badge: picked.withLock { $0 += 1; return $0 } == 1 ? "iron" : "fats", food: "beef")
            }
            let writing = Writing(words: "Leftovers", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(writing, at: .now))
            func entry() async throws -> Entry? {
                #expect(await sorter.processEntry(writing.id) == .saved)
                return try await diary.days(in: browser, at: .now)?.days.first?.entries.first
            }
            let vague = try await entry()
            #expect(vague?.isVague == true && vague?.badge == nil)
            for words in ["Leftovers, beef", "Leftovers, beef and more beef"] {
                let change = EntryChange(words: words)
                #expect(try await diary.edit(writing.id, making: change, in: browser, at: .now) == false)
                let filledIn = try await entry()
                #expect(filledIn?.words == words && filledIn?.isVague == false && filledIn?.badge?.id == "iron")
            }
        }
    }

    @Test
    func aMessageComesAtOnceAfterAnEditToo() async throws {
        let silent = StandIn { _ in throw ReadingError.refusedRequest(status: 529, message: "Overloaded") }
        try await withSite(reader: silent) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = UUID()
            ming.session = try await ming.write("Toast", id: toast, start: Start(), in: client).session
            #expect(try await ming.days(in: client)?.first?.entries.first?.help == nil)
            let words = #"{"words": "Peanuts, and I can't breathe"}"#
            _ = try await ming.ask(.patch, "/api/entries/\(toast)", body: words, in: client)
            #expect(try await ming.days(in: client)?.first?.entries.first?.help?.contains("911") == true)
        }
    }

    // MARK: Time

    /// Written at 13:00 in Toronto.
    @Test
    func aTimeTheyChooseStays() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            guard words != "Tea is good for you" else { return reading }
            reading.meals = [.init(dish: "toast", dishIsPlural: false, time: at("8:00"), foods: [])]
            reading.feelings = [
                .init(words: "", kind: .full, meal: 1, time: at("")), .init(words: "", kind: .hungry, meal: 1, time: at("10:00")),
            ]
            return reading
        }
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            let written = try Date("2026-12-22T18:00:00Z", strategy: .iso8601)
            let toronto = TimeZone(identifier: "America/Toronto")
            let toast = Writing(words: "Toast at 8, so full, hungry by 10", invite: invite, tickedIn: toronto)
            let browser = try newBrowser(await diary.save(toast, at: written))
            func change(_ entry: UUID, _ change: EntryChange) async throws -> [String] {
                _ = try await diary.edit(entry, making: change, in: browser, at: written + 60)
                _ = await sorter.processEntry(entry)
                return try await diary.days(in: browser, at: written + 60)?.days.map { day in
                    ([day.date] + day.entries.map(\.time)).joined(separator: " ")
                } ?? []
            }
            func times() async throws -> [String] {
                try await diary.postgres.query(
                    """
                    SELECT to_char(eaten_at AT TIME ZONE 'America/Toronto', 'DD HH24:MI ') || day FROM meals
                    UNION ALL
                    SELECT to_char(felt_at AT TIME ZONE 'America/Toronto', 'DD HH24:MI ') || day FROM feelings
                    ORDER BY 1
                    """,
                    logger: logger
                ).collect().map { try $0.decode(String.self) }
            }

            // It was full right then, so that goes along, and being hungry doesn't.
            let earlier = try await change(toast.id, .init(time: .init(day: "2026-12-22", minutes: 7 * 60 + 5)))
            #expect(earlier == ["2026-12-22 7:05"])
            #expect(try await times() == ["22 07:05 2026-12-22", "22 07:05 2026-12-22", "22 10:00 2026-12-22"])

            // It isn't 23:30 yet, so that was last night.
            let lastNight = try await change(toast.id, .init(time: .init(day: "2026-12-22", minutes: 23 * 60 + 30)))
            #expect(lastNight == ["2026-12-22 10:00", "2026-12-21 23:30"])
            let atNight = ["21 23:30 2026-12-21", "21 23:30 2026-12-21", "22 10:00 2026-12-22"]
            #expect(try await times() == atNight)

            // Claude reads the new words, and finds the same times as before.
            let newWords = try await change(toast.id, .init(words: "Toast with jam at 8, so full, hungry by 10"))
            #expect(newWords == lastNight)
            #expect(try await times() == atNight)

            // Without a meal or a feeling, the entry itself has the time.
            let tea = Writing(words: "Tea is good for you", browser: browser)
            _ = try await diary.save(tea, at: written + 30)
            let moved = try await change(tea.id, .init(time: .init(day: "2026-12-22", minutes: 12 * 60)))
            #expect(moved == ["2026-12-22 10:00 12:00", "2026-12-21 23:30"])
        }
    }

    // MARK: What makes no sense

    @Test
    func anEditThatMakesNoSenseChangesNothing() async throws {
        try await withSite(reader: Self.oneOfEach) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = UUID()
            ming.session = try await ming.write("Toast", id: toast, start: Start(), in: client).session
            let before = try await ming.days(in: client)
            let long = String(repeating: "a", count: 501)
            for (entry, body, status) in [
                ("\(toast)", #"{"words": " \n "}"#, HTTPResponse.Status.badRequest),
                ("\(toast)", #"{"words": "\#(long)"}"#, .unprocessableContent),
                ("\(toast)", #"{"time": {"day": "2026-02-31", "clock": "19:30"}}"#, .badRequest),
                ("\(toast)", #"{"time": {"day": "2026-12-24", "clock": "25:00"}}"#, .badRequest),
                ("\(UUID())", #"{"words": "Pita"}"#, .notFound),
                ("toast", #"{"words": "Pita"}"#, .notFound),
            ] {
                let reply = try await ming.ask(.patch, "/api/entries/\(entry)", body: body, in: client)
                #expect(reply.status == status, "\(body.prefix(60))")
            }
            #expect(try await ming.days(in: client) == before)
        }
    }

    private func all(_ query: PostgresQuery, _ config: ConfigReader) async throws -> [String] {
        try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
            try await postgres.query(query, logger: logger).collect().map { try $0.decode(String.self) }
        }
    }
}

/// What the words say about a time. Empty when they say nothing.
private func at(_ clock: String) -> EntryReading.Time {
    .init(day: .notSaid, clock: clock, half: .notSaid, part: .notSaid)
}
