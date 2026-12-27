import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// Undoing an entry takes everything about it away. These need a real PostgreSQL.
@Suite
struct UndoTests {
    /// Finds one of everything in each entry.
    private let reader = StandIn { words in
        let time = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        var reading = EntryReading.nothing
        reading.healthNotes = [.diabetes]
        reading.meals = [
            .init(dish: words, dishIsPlural: false, time: time, foods: [.init(words: words, food: "bread")])
        ]
        reading.feelings = [.init(words: words, kind: .full, meal: 1, time: time)]
        reading.claims = [.init(words: words, food: "bread", saysAvoid: false, aboutDieting: false)]
        return reading
    }

    private let tables = ["entries", "meals", "meal_foods", "feelings", "claims", "health_notes"]

    @Test
    func takesEverythingAboutThisEntryAway() async throws {
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = UUID()
            ming.session = try await ming.write("Toast", id: toast, start: Start(), in: client).session
            _ = try await ming.write("Pita", in: client)
            for table in tables { #expect(try await count(table, config: config) == 2, "\(table)") }

            #expect(try await undo(toast, by: ming, in: client) == .noContent)
            for table in tables { #expect(try await count(table, config: config) == 1, "\(table)") }
            #expect(try await ming.days(in: client)?.first?.entries.map(\.words) == ["Pita"])
            // Another tab was faster, or it never was an entry.
            #expect(try await undo(toast, by: ming, in: client) == .notFound)
            #expect(try await ming.ask(.delete, "/api/entries/toast", in: client).status == .notFound)
        }
    }

    @Test
    func anUndoneEntryDoesNotCountAsOneOfTheThree() async throws {
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let toast = UUID()
            ming.session = try await ming.write("Toast", id: toast, start: Start(), in: client).session
            for words in ["Pita", "Naan"] { _ = try await ming.write(words, in: client) }
            #expect(try await ming.write("Bagel", in: client).status == .conflict)

            #expect(try await undo(toast, by: ming, in: client) == .noContent)
            #expect(try await ming.session(in: client).left == 1)
            #expect(try await ming.write("Bagel", in: client).written?.left == 0)
        }
    }

    @Test
    func worksWhileClaudeIsStillReading() async throws {
        try await withDiary { diary, invite in
            let writing = Writing(words: "Toast", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(writing, at: .now))
            let late = StandIn { words in
                #expect(try await diary.undo(writing.id, in: browser, at: .now))
                return try await reader.read(words)
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: late)
            #expect(await sorter.processEntry(writing.id) == .waits)
            for table in tables {
                let rows = try await diary.postgres.query(
                    "SELECT FROM \(unescaped: table)", logger: Logger(label: "undo-tests")
                ).collect()
                #expect(rows.isEmpty, "\(table)")
            }
        }
    }

    private func undo(
        _ entry: UUID, by browser: Browser, in client: any TestClientProtocol
    ) async throws -> HTTPResponse.Status {
        try await browser.ask(.delete, "/api/entries/\(entry)", in: client).status
    }
}
