import API
import BadgeRules
import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// The margins of the book: the latest entry that fits a section, and room to write. Most of these need a real
/// PostgreSQL.
@Suite
struct MarginTests {
    /// Every part of an entry between two semicolons is a meal. "Yesterday" is about yesterday, and "Slept" is no meal.
    private static let reader = StandIn { words in
        var reading = EntryReading.nothing
        if words.contains("dizzy") { reading.safety = .dizzyOrShaky }
        reading.meals = words.split(separator: ";").filter { !$0.contains("Slept") }.map { meal in
            let day: EntryReading.Time.Day = meal.contains("yesterday") ? .yesterday : .notSaid
            return .init(
                dish: "", dishIsPlural: false, time: .init(day: day, clock: "", half: .notSaid, part: .notSaid),
                foods: meal.contains("rice") ? [.init(words: "rice", food: "rice")] : [])
        }
        return reading
    }

    /// Someone with an account, whose entries fit what the test says.
    private struct Ming {
        var browser: Browser
        let client: any TestClientProtocol
        let config: ConfigReader

        /// - Parameter fits: such as `{"grain-foods": "rice", "the-route": null}`.
        func write(_ words: String, fits: String) async throws {
            let id = UUID()
            _ = try await browser.write(words, id: id, in: client)
            try await run("UPDATE entries SET fits = \(unescaped: "'\(fits)'")::jsonb WHERE id = \(id)", config: config)
        }

        /// What the margin says, with "had" for a meal and "wrote" for anything else.
        func line(in section: String) async throws -> String? {
            let margin = try await browser.margin(of: section, in: client)
            #expect((margin.latest == nil) == (margin.isMeal == nil) && (margin.latest == nil) == (margin.day == nil))
            #expect((margin.latest == nil) == (margin.time == nil))
            guard let latest = margin.latest, let day = margin.day else { return nil }
            // It leads to a day that has the entry, at the same time.
            let reply = try await browser.ask(.get, "/api/days/\(day)", in: client)
            let entries = try JSONDecoder().decode(DiaryDay.self, from: Data(reply.text.utf8)).entries
            #expect(entries.contains { $0.words == latest.words && $0.time == margin.time })
            return "\(margin.isMeal == true ? "had" : "wrote") \(latest.date): \(latest.words)"
        }
    }

    private func withMing(_ test: @Sendable (Ming, _ today: String, _ yesterday: String) async throws -> Void) async throws {
        try await withSite(reader: Self.reader) { client, config in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Slept well", start: Start(), in: client).session
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            // Whatever the rules said.
            try await run("UPDATE entries SET fits = NULL", config: config)
            let zone = TimeZone(identifier: "America/Toronto")!
            try await test(
                Ming(browser: browser, client: client, config: config), day(of: .now, in: zone),
                day(of: .now.addingTimeInterval(-24 * 60 * 60), in: zone))
        }
    }

    // MARK: Their own meal

    /// Every badge that fits, with the food that does.
    @Test
    func anEntryKnowsTheSectionsItFits() async throws {
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: Self.reader,
                everyBadge: { _ in
                    [("the-route", nil), ("iron", "beef"), ("iron", "tofu")].map { BroughtBadge(badge: $0, food: $1) }
                })
            func fits() async throws -> String? {
                try await diary.postgres.query("SELECT fits::text FROM entries", logger: diary.logger)
                    .collect()[0].decode(String?.self)
            }
            let soup = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(soup, at: .now))
            #expect(await sorter.processEntry(soup.id) == .saved)
            #expect(try await fits() == #"{"iron": "beef", "the-route": null}"#)

            // Written again, it isn't calm any more.
            _ = try await diary.edit(soup.id, making: .init(words: "Soup, and dizzy"), in: browser, at: .now)
            #expect(await sorter.processEntry(soup.id) == .saved)
            #expect(try await fits() == nil)

            // Not only the first one of a diary.
            _ = try await diary.edit(soup.id, making: .init(words: "Soup"), in: browser, at: .now)
            #expect(await sorter.processEntry(soup.id) == .saved)
            let rice = Writing(words: "Rice", browser: browser)
            _ = try await diary.save(rice, at: .now)
            #expect(await sorter.processEntry(rice.id) == .saved)
            let known = try await diary.postgres.query(
                "SELECT words FROM entries WHERE fits ? 'iron' ORDER BY words", logger: diary.logger
            ).collect().map { try $0.decode(String.self) }
            #expect(known == ["Rice", "Soup"])
        }
    }

    @Test
    func theLatestOneStandsThere() async throws {
        try await withMing { ming, today, yesterday in
            #expect(try await ming.line(in: "grain-foods") == nil)
            try await ming.write("Rice", fits: #"{"grain-foods": "rice"}"#)
            #expect(try await ming.line(in: "grain-foods") == "had \(today): Rice")
            #expect(try await ming.line(in: "iron") == nil)

            // Written later, but it's about an earlier day.
            try await ming.write("Fried rice yesterday", fits: #"{"grain-foods": "rice", "iron": "rice"}"#)
            #expect(try await ming.line(in: "grain-foods") == "had \(today): Rice")
            #expect(try await ming.line(in: "iron") == "had \(yesterday): Fried rice yesterday")

            // One of its meals has the rice, and any meal takes the route.
            let two = "Soup; rice yesterday"
            try await ming.write(two, fits: #"{"iron": "rice", "the-route": null}"#)
            #expect(try await ming.line(in: "iron") == "had \(yesterday): \(two)")
            #expect(try await ming.line(in: "the-route") == "had \(today): \(two)")

            // After a flight to the west it is from tomorrow, and today has it until then.
            try await run("UPDATE meals SET day = day + 1", config: ming.config)
            #expect(try await ming.line(in: "grain-foods")?.hasSuffix(": Rice") == true)
        }
    }

    /// They wrote it today, whatever day the meal beside it is from.
    @Test
    func onlyAMealIsSomethingTheyHad() async throws {
        try await withMing { ming, today, yesterday in
            let both = "Fried rice yesterday; Slept badly"
            try await ming.write(both, fits: #"{"grain-foods": "rice", "hunger-has-many-causes": null}"#)
            #expect(try await ming.line(in: "grain-foods") == "had \(yesterday): \(both)")
            #expect(try await ming.line(in: "hunger-has-many-causes") == "wrote \(today): \(both)")

            try await ming.write("Slept after a walk", fits: #"{"moving-after-a-meal": null}"#)
            #expect(try await ming.line(in: "moving-after-a-meal") == "wrote \(today): Slept after a walk")

            // They changed both the words and the day.
            try await run(
                """
                UPDATE entries SET edited_words = 'Slept in', chosen_day = \(yesterday)::date
                WHERE words = 'Slept after a walk'
                """, config: ming.config)
            #expect(try await ming.line(in: "moving-after-a-meal") == "wrote \(yesterday): Slept in")
        }
    }

    @Test
    func nobodyElseIsQuoted() async throws {
        try await withMing { ming, today, _ in
            var lin = Browser(invite: try await newCode(["Lin"], config: ming.config))
            lin.session = try await lin.write("Rice of Lin", start: Start(), in: ming.client).session
            try await run(
                """
                UPDATE entries SET fits = '{"iron": "rice"}' WHERE words = 'Rice of Lin'
                """, config: ming.config)
            #expect(try await ming.line(in: "iron") == nil)
            try await ming.write("Rice", fits: #"{"iron": "rice"}"#)
            #expect(try await ming.line(in: "iron") == "had \(today): Rice")
        }
    }

    /// The whole list under "Quoting" in `product/food-almanac.md`.
    @Test(arguments: [
        "it isn’t in English": "UPDATE entries SET in_english = false",
        "it says to avoid a food": "INSERT INTO claims SELECT id, 1, NULL, 'Bread is bad', true, false FROM entries",
        "it is about losing weight": "INSERT INTO claims SELECT id, 1, NULL, 'A detox', false, true FROM entries",
        "something may be serious": "UPDATE entries SET safety = 'dizzy_or_shaky' WHERE words = 'Slept well'",
        "something isn’t read yet": "UPDATE entries SET state = 'waiting' WHERE words = 'Slept well'",
        "we couldn’t read something": "UPDATE entries SET state = 'given_up' WHERE words = 'Slept well'",
        "they mentioned a pregnancy": "INSERT INTO health_notes SELECT id, 'pregnancy' FROM entries",
        "badges are stopped": "UPDATE users SET badges_stopped_at = now()",
    ])
    func neverQuotes(why: String, change: String) async throws {
        try await withMing { ming, today, _ in
            try await ming.write("Rice", fits: #"{"iron": "rice"}"#)
            #expect(try await ming.line(in: "iron") == "had \(today): Rice")
            try await run(PostgresQuery(unsafeSQL: change), config: ming.config)
            #expect(try await ming.line(in: "iron") == nil)
        }
    }

    /// It only matters in some sections.
    @Test
    func aHealthNoteKeepsTheOtherSections() async throws {
        try await withMing { ming, today, _ in
            try await ming.write("Rice", fits: #"{"iron": "rice", "grain-foods": "rice"}"#)
            try await run("INSERT INTO health_notes SELECT id, 'pregnancy' FROM entries", config: ming.config)
            #expect(try await ming.line(in: "iron") == nil)
            #expect(try await ming.line(in: "grain-foods") == "had \(today): Rice")
        }
    }

    // MARK: Writing in the margin

    @Test
    func aNoteIsThereOnTheirOtherDevice() async throws {
        try await withGoogle { client, config, google in
            let ming = GoogleAccount(id: "1001", email: "ming@example.com")
            var phone = Browser(invite: try await newCode(["Ming"], config: config))
            // Without an account, there is no margin.
            _ = try await phone.answerInTheBook("water", "cucumber", in: client)
            #expect(try await phone.margin(of: "water", in: client) == BookMargin())
            #expect(try await phone.write("Hi", inMarginOf: "water", in: client) == .notFound)

            _ = try await phone.signIn(as: ming, at: google, in: client)
            #expect(try await phone.margin(of: "water", in: client) == BookMargin(note: ""))
            let note = "Mum’s soup,\nand “cucumber” 🥒"
            #expect(try await phone.write(note, inMarginOf: "water", in: client) == .noContent)

            var computer = Browser()
            _ = try await computer.signIn(as: ming, at: google, in: client)
            #expect(try await computer.margin(of: "water", in: client) == BookMargin(note: note))
            #expect(try await computer.write("Tea too", inMarginOf: "water", in: client) == .noContent)
            #expect(try await phone.margin(of: "water", in: client).note == "Tea too")

            // Each section has its own.
            _ = try await phone.answerInTheBook("fibre", "beans", in: client)
            #expect(try await phone.margin(of: "fibre", in: client).note == "")
            #expect(try await phone.write("Oats", inMarginOf: "fibre", in: client) == .noContent)

            // Someone else has a margin of their own.
            var other = Browser(invite: try await newCode(["Lin"], config: config))
            _ = try await other.answerInTheBook("water", "cucumber", in: client)
            _ = try await other.signIn(as: .init(id: "1002", email: "lin@example.com"), at: google, in: client)
            #expect(try await other.margin(of: "water", in: client).note == "")
            #expect(try await other.write("Mine", inMarginOf: "water", in: client) == .noContent)
            #expect(try await phone.margin(of: "water", in: client).note == "Tea too")

            // Taken out again, nothing stays.
            #expect(try await phone.write(" \n", inMarginOf: "water", in: client) == .noContent)
            #expect(try await computer.margin(of: "water", in: client).note == "")
            #expect(try await computer.margin(of: "fibre", in: client).note == "Oats")
            #expect(try await other.margin(of: "water", in: client).note == "Mine")
            #expect(try await count("user_sections", config: config) == 2)
        }
    }

    @Test
    func onlyAPageInColourHasRoom() async throws {
        try await withMing { ming, _, _ in
            var browser = ming.browser
            // In pencil, a food they have the badge of, and nothing at all.
            #expect(try await browser.margin(of: "water", in: ming.client) == BookMargin())
            try await run(
                """
                INSERT INTO user_badges (user_id, badge, kind, day) SELECT id, 'noodles', 'food', current_date FROM users
                """, config: ming.config)
            for section in ["water", "noodles", "nothing"] {
                #expect(try await browser.write("Hi", inMarginOf: section, in: ming.client) == .notFound)
            }
            #expect(try await browser.ask(.get, "/api/margins/nothing", in: ming.client).status == .notFound)

            // As long as an entry, and counted the way a browser does.
            _ = try await browser.answerInTheBook("water", "cucumber", in: ming.client)
            let longest = String(repeating: "🥒", count: 250)
            #expect(try await browser.write(longest, inMarginOf: "water", in: ming.client) == .noContent)
            #expect(try await browser.write(longest + "!", inMarginOf: "water", in: ming.client) == .unprocessableContent)
            #expect(try await browser.margin(of: "water", in: ming.client).note == longest)

            // What they wrote there is theirs, also in a hard time.
            try await run("UPDATE users SET badges_stopped_at = now()", config: ming.config)
            #expect(try await browser.margin(of: "water", in: ming.client) == BookMargin(note: longest))
            #expect(try await browser.write("Hi", inMarginOf: "water", in: ming.client) == .noContent)
        }
    }

    // MARK: A question to think about

    /// Three are about days they wrote on. Those come later.
    @Test
    func aQuestionComesWithTheBadge() throws {
        let book = try Book(folder: contentFolder)
        let sections = book.chapters.flatMap(\.sections)
        let asked = sections.filter { Components.Schemas.Section(id: $0, book.section($0)!).margin != nil }
        let later = sections.filter { book.section($0)?.lesson.margin?.comesWithTheBadge == false }
        #expect(asked.count == 16)
        #expect(Set(later) == ["hunger-has-many-causes", "what-keeps-you-full", "link-or-cause"])
    }
}
