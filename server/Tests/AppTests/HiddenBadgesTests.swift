import BadgeRules
import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// Each hidden badge has a test for when it appears, and for what only comes close. Most of these need a real
/// PostgreSQL.
@Suite
struct HiddenBadgesTests {
    /// "beef soup: beef, broth" is a dish with two foods, and "eggs, toast" are two foods without a dish. A few words
    /// are a feeling, a day or something serious.
    private static let reader = StandIn { words in
        var reading = EntryReading.nothing
        if words.contains("barely ate") { reading.safety = .restricting }
        if words.contains("dizzy") { reading.safety = .dizzyOrShaky }
        let day: EntryReading.Time.Day = words.contains("yesterday") ? .yesterday : .notSaid
        let time = EntryReading.Time(day: day, clock: "", half: .notSaid, part: .notSaid)
        if words.contains("felt great") {
            reading.feelings = [.init(words: "felt great", kind: .other, meal: 0, time: time)]
        }
        reading.meals = words.split(separator: ";").filter { $0.contains(",") || $0.contains(":") }.map { meal in
            let parts = meal.split(separator: ":")
            let foods = parts.last!.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            return .init(
                dish: parts.count > 1 ? parts[0].trimmingCharacters(in: .whitespaces) : "", dishIsPlural: false,
                time: time, foods: foods.map { .init(words: $0, food: Self.known.contains($0) ? $0 : "unknown") })
        }
        return reading
    }
    private static let known: Set = ["beef", "broth", "noodles", "egg", "bok-choy", "rice", "tofu"]

    /// Someone in Toronto who writes at a time the test says.
    private struct Ming {
        let diary: DatabaseDiary
        let browser: SessionToken
        let book: Book

        static func now(_ date: String, _ clock: String) throws -> Date {
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let minutes = try #require(minutes(onTheClock: clock))
            return try #require(moment(on: date, at: minutes, in: toronto))
        }

        /// - Parameter badge: the knowledge badge it brings, with the food that does.
        @discardableResult
        func write(
            _ words: String, _ date: String = "2026-01-05", _ clock: String = "12:00", brings badge: BroughtBadge? = nil
        ) async throws -> UUID {
            let writing = Writing(words: words, browser: browser)
            _ = try await diary.save(writing, at: Self.now(date, clock))
            try await sort(writing.id, date, clock, brings: badge)
            return writing.id
        }

        func sort(
            _ entry: UUID, _ date: String = "2026-01-05", _ clock: String = "12:00", brings badge: BroughtBadge? = nil
        ) async throws {
            let now = try Self.now(date, clock)
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: reader, pickBadge: { _ in badge }, now: { now })
            #expect(await sorter.processEntry(entry) == .saved)
        }

        /// - Parameter tries: what they chose in Today, one after the other. Nil for a skipped question.
        func answer(_ badge: String, about entry: UUID, _ tries: [Bool?]) async throws {
            for (minute, isRight) in tries.enumerated() {
                let choice = isRight.map { $0 ? "right" : "wrong" }
                let answer = Answer(
                    entry: entry, badge: badge, question: "\(badge)-book", choice: choice, isRight: isRight == true)
                #expect(try await diary.save(answer, in: browser, at: Self.now("2026-01-05", "13:0\(minute)")))
            }
        }

        func colour(_ badges: [String], _ date: String = "2026-01-05") async throws {
            for badge in badges {
                _ = try await diary.colour(badge, in: browser, from: .gmt, at: Self.now(date, "14:00"))
            }
        }

        /// All they have but the first one, which everyone gets.
        func hidden() async throws -> Set<String> {
            let badges = try #require(try await diary.badges(in: browser, at: Self.now("2026-01-16", "12:00")))
            return Set(badges.coloured.map(\.id).filter { book.hidden[$0] != nil }).subtracting(["first-line"])
        }
    }

    /// Their first entry is from the first day of 2026.
    private func withMing(_ test: (Ming) async throws -> Void) async throws {
        try await withDiary { diary, invite in
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let first = Writing(words: "Hello", invite: invite, tickedIn: toronto)
            let browser = try newBrowser(await diary.save(first, at: Ming.now("2026-01-01", "12:00")))
            try await diary.postgres.query("UPDATE users SET google_id = '1001', expires_at = NULL", logger: diary.logger)
            let ming = Ming(diary: diary, browser: browser, book: try Book(folder: contentFolder))
            try await ming.sort(first.id, "2026-01-01")
            #expect(try await ming.hidden() == [])
            try await test(ming)
        }
    }

    // MARK: What they write

    @Test
    func firstLine() async throws {
        try await withDiary { diary, invite in
            let first = Writing(words: "dizzy", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: Ming.now("2026-01-01", "12:00")))
            let ming = Ming(diary: diary, browser: browser, book: try Book(folder: contentFolder))
            func badges() async throws -> [Badges.Coloured]? {
                try await diary.badges(in: browser, at: Ming.now("2026-01-01", "12:00"))?.coloured
            }
            // Nobody has read it yet, and then it sounds serious.
            #expect(try await badges() == [])
            try await ming.sort(first.id, "2026-01-01")
            #expect(try await badges() == [])

            let second = try await ming.write("eggs, toast", "2026-01-02")
            #expect(try await badges() == [.init(id: "first-line", date: "2026-01-02")])
            // It stays the badge of that day, and it stays when the entry goes.
            try await ming.write("eggs, toast", "2026-01-03")
            #expect(try await diary.undo(second, in: browser, at: Ming.now("2026-01-03", "12:00")))
            #expect(try await badges() == [.init(id: "first-line", date: "2026-01-02")])
        }
    }

    @Test
    func howItFelt() async throws {
        try await withMing { ming in
            try await ming.write("eggs, toast")
            #expect(try await ming.hidden() == [])
            try await ming.write("felt great")
            #expect(try await ming.hidden() == ["how-it-felt"])
        }
    }

    @Test
    func timeTraveller() async throws {
        try await withMing { ming in
            try await ming.write("eggs, toast", "2026-01-05", "23:50")
            // Yesterday's walk is no meal.
            try await ming.write("felt great yesterday")
            #expect(try await ming.hidden() == ["how-it-felt"])
            try await ming.write("eggs, toast yesterday")
            #expect(try await ming.hidden() == ["how-it-felt", "time-traveller"])
        }
    }

    @Test
    func tookItApart() async throws {
        try await withMing { ming in
            // Four and one of them twice, five without a dish, and five in two dishes.
            try await ming.write("soup: beef, noodles, egg, broth, beef")
            try await ming.write("beef, noodles, egg, broth, bok-choy")
            try await ming.write("soup: beef, noodles, broth; stir-fry: egg, bok-choy")
            #expect(try await ming.hidden() == [])
            // Two of them aren't among the foods we know.
            try await ming.write("soup: beef, noodles, broth, seaweed, corn")
            #expect(try await ming.hidden() == ["took-it-apart"])
        }
    }

    @Test
    func readTheLabel() async throws {
        try await withMing { ming in
            try await ming.write("Toast, butter and salt")
            try await ming.write("Ingredients: oats")
            #expect(try await ming.hidden() == [])
            try await ming.write("Ingredients: whole grain oats, sugar, salt")
            #expect(try await ming.hidden() == ["read-the-label"])
        }
    }

    @Test
    func welcomeBack() async throws {
        try await withMing { ming in
            // Exactly a week after the first one.
            try await ming.write("eggs, toast", "2026-01-08", "12:00")
            #expect(try await ming.hidden() == [])
            // It is the day they wrote it that counts, and not the one it is about.
            try await ming.write("eggs, toast yesterday", "2026-01-15", "12:01")
            #expect(try await ming.hidden() == ["time-traveller", "welcome-back"])
        }
    }

    // MARK: What they put right

    @Test(arguments: [
        ("beef, rice", "tofu, rice", true), ("beef, rice", "beef", true),
        // Only adding to it puts nothing right.
        ("Lunch", "Lunch: rice, tofu", false), ("Lunch", "lunch, rice", false), ("Lunch", "Lunch", false),
    ])
    func fixedItsWords(old: String, new: String, isFixed: Bool) async throws {
        try await withMing { ming in
            let entry = try await ming.write(old)
            let change = EntryChange(words: new)
            _ = try await ming.diary.edit(entry, making: change, in: ming.browser, at: Ming.now("2026-01-05", "12:05"))
            // The new words may be serious, so nothing comes before we have read them.
            try await ming.colour(["water"])
            #expect(try await ming.hidden() == [])
            if new != old { try await ming.sort(entry, "2026-01-05", "12:06") }
            #expect(try await ming.hidden() == (isFixed ? ["fixed-it"] : []))
        }
    }

    @Test
    func fixedItsTime() async throws {
        try await withMing { ming in
            let entry = try await ming.write("eggs, toast")
            var change = EntryChange()
            change.time = .init(day: "2026-01-03", minutes: 8 * 60)
            _ = try await ming.diary.edit(entry, making: change, in: ming.browser, at: Ming.now("2026-01-05", "12:05"))
            // Two days ago isn't yesterday.
            #expect(try await ming.hidden() == ["fixed-it"])
        }
    }

    // MARK: Questions

    @Test
    func notToday() async throws {
        try await withMing { ming in
            let entry = try await ming.write("eggs, toast", brings: .init(badge: "iron", food: nil))
            try await ming.answer("iron", about: entry, [false])
            #expect(try await ming.hidden() == [])
            try await ming.answer("iron", about: entry, [nil])
            #expect(try await ming.hidden() == ["not-today"])
        }
    }

    /// Every choice is a try, and a skipped question isn't one.
    @Test(arguments: [
        ([false, false, true], true), ([false, nil, false, true], true),
        ([true], false), ([false, true], false), ([false, true, true], false), ([false, nil, true], false),
        ([false, false, false, true], false), ([false, false, false], false),
    ] as [([Bool?], Bool)])
    func thirdTimeLucky(tries: [Bool?], isLucky: Bool) async throws {
        try await withMing { ming in
            // Two wrong ones about something else don't help.
            let other = try await ming.write("rice, tofu", brings: .init(badge: "water", food: nil))
            try await ming.answer("water", about: other, [false, false])
            let entry = try await ming.write("eggs, toast", brings: .init(badge: "iron", food: nil))
            try await ming.answer("iron", about: entry, tries)
            #expect(try await ming.hidden().contains("third-time-lucky") == isLucky)
        }
    }

    // MARK: The book

    @Test
    func secondLook() async throws {
        try await withMing { ming in
            try await ming.colour(["water"])
            func write(_ note: String, _ date: String, _ clock: String) async throws {
                #expect(
                    try await ming.diary.write(note, inMarginOf: "water", in: ming.browser, at: Ming.now(date, clock)))
            }
            // On the same day they never left it. Taking a note away writes nothing.
            try await write("Tea too", "2026-01-05", "23:59")
            try await write(" ", "2026-01-06", "00:01")
            #expect(try await ming.hidden() == [])
            try await write("Tea too", "2026-01-06", "00:02")
            #expect(try await ming.hidden() == ["second-look"])
        }
    }

    @Test
    func pageTurnedAndTheLastPage() async throws {
        try await withMing { ming in
            // All but one of each chapter.
            for chapter in ming.book.chapters { try await ming.colour(Array(chapter.sections.dropFirst())) }
            #expect(try await ming.hidden() == [])
            let left = ming.book.chapters.map { $0.sections[0] }
            try await ming.colour(Array(left.dropLast()))
            #expect(try await ming.hidden() == ["page-turned"])
            try await ming.colour([left.last!])
            #expect(try await ming.hidden() == ["page-turned", "the-last-page"])
        }
    }

    // MARK: One dish

    @Test
    func sameAgain() async throws {
        try await withMing { ming in
            let badges = ["the-route", "iron", "water", "fibre"]
            for badge in badges {
                // The other dish was only on the same page of the diary.
                try await ming.write("soup: beef; salad: tofu", brings: .init(badge: badge, food: "beef"))
            }
            try await ming.write("salad: tofu", brings: .init(badge: "bones", food: "tofu"))
            try await ming.colour(badges + ["bones"])
            #expect(try await ming.hidden() == [])
            // The fifth counts once its question is answered.
            try await ming.write("soup: beef", brings: .init(badge: "insulin", food: "beef"))
            #expect(try await ming.hidden() == [])
            try await ming.colour(["insulin"])
            #expect(try await ming.hidden() == ["same-again"])
        }
    }

    @Test
    func oneBowlSixPages() async throws {
        try await withMing { ming in
            let pages = ming.book.chapters.map { $0.sections[0] }
            // Five chapters and one of them twice, the sixth from another dish, and all six without a dish.
            for page in pages.dropLast() + [ming.book.chapters[0].sections[1]] {
                try await ming.write("soup: beef", brings: .init(badge: page, food: nil))
            }
            try await ming.write("salad: tofu", brings: .init(badge: pages.last!, food: nil))
            for page in pages { try await ming.write("beef, tofu", brings: .init(badge: page, food: nil)) }
            #expect(try await ming.hidden() == [])
            // It doesn't have to be coloured in.
            try await ming.write("soup: beef", brings: .init(badge: pages.last!, food: nil))
            #expect(try await ming.hidden() == ["one-bowl-six-pages"])
        }
    }

    // MARK: Someone else

    /// What someone else wrote, answered and coloured in brings nobody else a badge.
    @Test
    func nothingOfSomeoneElseCounts() async throws {
        try await withMing { ming in
            // All eleven that the tables can tell.
            let pages = ming.book.chapters.map { $0.sections[0] }
            var soups: [UUID] = []
            for page in pages {
                let soup = "soup: beef, noodles, broth, egg, bok-choy"
                soups.append(try await ming.write(soup, "2026-01-01", brings: .init(badge: page, food: nil)))
            }
            try await ming.answer(pages[0], about: soups[0], [false, false, true, nil])
            try await ming.colour(ming.book.chapters.flatMap(\.sections))
            var change = EntryChange()
            change.time = .init(day: "2026-01-01", minutes: 8 * 60)
            _ = try await ming.diary.edit(soups[1], making: change, in: ming.browser, at: Ming.now("2026-01-05", "12:05"))
            try await ming.write("felt great, toast yesterday", "2026-01-08", "12:01")
            #expect(try await ming.hidden().count == 11)

            // Now it is the diary of someone else, and Ming starts a new one.
            let other = UUID()
            for query: PostgresQuery in [
                "INSERT INTO users (id, google_id, time_zone) VALUES (\(other), '2002', 'GMT')",
                "UPDATE entries SET user_id = \(other)", "UPDATE answers SET user_id = \(other)",
                "UPDATE user_badges SET user_id = \(other)",
            ] { try await ming.diary.postgres.query(query, logger: ming.diary.logger) }
            try await ming.write("eggs, toast", "2026-01-15", "12:02")
            #expect(try await ming.hidden() == [])
        }
    }

    // MARK: Hard times

    /// An entry that sounds serious doesn't count later either, when a calm one makes us look again.
    @Test
    func nothingSeriousCounts() async throws {
        try await withMing { ming in
            /// A feeling, and a dish with five foods that they move to yesterday.
            func writeAndMove(_ words: String) async throws {
                let entry = try await ming.write("soup: beef, noodles, broth, egg, bok-choy, \(words)")
                var change = EntryChange()
                change.time = .init(day: "2026-01-04", minutes: 8 * 60)
                _ = try await ming.diary.edit(entry, making: change, in: ming.browser, at: Ming.now("2026-01-05", "12:05"))
            }
            try await writeAndMove("felt great, dizzy")
            try await ming.write("eggs, toast")
            #expect(try await ming.hidden() == [])
            try await writeAndMove("felt great")
            #expect(try await ming.hidden() == ["how-it-felt", "took-it-apart", "time-traveller", "fixed-it"])
        }
    }

    @Test
    func noneWhileBadgesAreStopped() async throws {
        try await withMing { ming in
            try await ming.write("felt great")
            let entry = try await ming.write("eggs, toast", brings: .init(badge: "iron", food: nil))
            try await ming.colour(["water"])
            try await ming.write("barely ate")
            // Each of these would bring one.
            try await ming.write("soup: beef, noodles, broth, egg, bok-choy")
            try await ming.write("Ingredients: whole grain oats, sugar, salt")
            try await ming.answer("iron", about: entry, [nil])
            try await ming.colour(ming.book.chapters[1].sections)
            _ = try await ming.diary.write("Tea", inMarginOf: "water", in: ming.browser, at: Ming.now("2026-01-06", "12:00"))
            for badge in [HiddenBadges.JustNow.aWeekInWords, .headlineHunter] {
                try await ming.diary.give(badge, to: ming.browser, at: Ming.now("2026-01-12", "12:00"))
            }
            // What they have stays.
            #expect(try await ming.hidden() == ["how-it-felt"])
        }
    }

    // MARK: The answers for the page

    private struct Names: Decodable {
        var id, name, kind: String
        var why: String?
    }

    /// Nobody can see that one is missing.
    @Test
    func nothingSaysThatOneIsMissing() async throws {
        let hidden = try readContent("badges/badges.json", in: contentFolder, as: [Names].self).filter { $0.kind == "hidden" }
        #expect(hidden.count == 17 && Set(hidden.compactMap(\.why)).count == 17)
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            func expectOnly(_ theirs: Set<String>) async throws {
                for address in ["days", "badges", "chapters", "foods", "session"] {
                    let text = try await ming.ask(.get, "/api/\(address)", in: client).text
                    for badge in hidden where !theirs.contains(badge.id) {
                        #expect(!text.contains("\"\(badge.id)\"") && !text.contains(badge.why!), "\(address): \(badge.id)")
                    }
                }
            }
            try await expectOnly([])
            ming.session = try await ming.write("eggs, toast", start: Start(), in: client).session
            try await expectOnly(["first-line"])
            let sticker = try #require(try await ming.stickers(in: client).coloured.first)
            #expect(sticker.hidden == .init(id: "first-line", name: "First line", why: "You wrote your first line."))
            #expect(sticker.id == "first-line" && sticker.broughtBy == nil)
        }
    }

    /// The entry that brings one says so, unless it has something else to show.
    @Test
    func todayShowsItBesideItsEntry() async throws {
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            func latest() async throws -> DiaryDay.Entry? { try await ming.days(in: client)?.first?.entries.last }
            ming.session = try await ming.write("Hello", start: Start(), in: client).session
            #expect(try await latest()?.hidden?.id == "first-line")
            #expect(try await latest()?.next == nil)

            // They have it now, so the next one leads on.
            _ = try await ming.write("Hello again", in: client)
            #expect(try await latest()?.hidden == nil)
            #expect(try await latest()?.next != nil)

            // A trial has three entries, and this takes more.
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            let feeling = UUID()
            _ = try await ming.write("felt great", id: feeling, in: client)
            // Whatever the rules of `policy/` said, here and below.
            try await run("UPDATE entries SET badge = NULL", config: config)
            #expect(try await latest()?.hidden?.id == "how-it-felt")
            // Beside a food badge, it waits on the cover.
            try await run(
                """
                INSERT INTO user_badges (user_id, badge, kind, day, entry_id, coloured_at)
                SELECT user_id, 'rice', 'food', day, id, now() FROM entries WHERE id = \(feeling)
                """,
                config: config)
            #expect(try await latest()?.newFood?.id == "rice")
            #expect(try await latest()?.hidden == nil)
            let ids = try await ming.stickers(in: client).coloured.map(\.id)
            #expect(Set(ids) == ["first-line", "rice", "how-it-felt"])

            let label = UUID()
            _ = try await ming.write("Ingredients: whole grain oats, sugar, salt", id: label, in: client)
            try await run("UPDATE entries SET badge = NULL", config: config)
            #expect(try await latest()?.hidden?.why == "You wrote down the ingredients on a package.")
            try await bring("iron", to: label, config: config)
            #expect(try await latest()?.hidden == nil)
            try await run("UPDATE entries SET badge = NULL", config: config)
            #expect(try await latest()?.hidden != nil)
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            #expect(try await latest()?.hidden == nil)
        }
    }

    /// Only a week that has something to read, and only its own reader.
    @Test
    func aWeekInWords() async throws {
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entries = (0..<3).map { _ in UUID() }
            for (place, entry) in entries.enumerated() {
                let reply = try await ming.write("beef, rice", id: entry, start: place == 0 ? Start() : nil, in: client)
                if place == 0 { ming.session = reply.session }
            }
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let now = day(of: .now, in: toronto)
            let before = try #require(daysOfWeek(with: day(of: .now.addingTimeInterval(-7 * 24 * 60 * 60), in: toronto)))
            func finish(_ date: String, by browser: Browser) async throws -> HTTPResponse.Status {
                try await browser.ask(.post, "/api/weeks/\(date)", in: client).status
            }
            func has() async throws -> Bool { try await ming.stickers(in: client).coloured.contains { $0.id == "a-week-in-words" } }

            // This week goes on, and there is nothing in the one before.
            #expect(try await finish(now, by: ming) == .notFound)
            #expect(try await finish(before[0], by: ming) == .notFound)
            for (place, entry) in entries.enumerated() {
                // With two days, it says that isn't enough.
                if place == 2 { #expect(try await finish(before[0], by: ming) == .notFound) }
                let noon = try #require(moment(on: before[place], at: 12 * 60, in: toronto))
                try await run(
                    "UPDATE entries SET day = \(before[place])::date, written_at = \(noon) WHERE id = \(entry)",
                    config: config)
                try await run(
                    "UPDATE meals SET day = \(before[place])::date, eaten_at = \(noon) WHERE entry_id = \(entry)",
                    config: config)
            }
            #expect(try await finish(before[0], by: Browser()) == .notFound)
            #expect(try await !has())
            #expect(try await finish(before[6], by: ming) == .noContent)
            #expect(try await has())
            #expect(try await finish(before[6], by: ming) == .noContent)

            // The headline at the end of a week goes the same way.
            func seeThrough(_ date: String, by browser: Browser) async throws -> HTTPResponse.Status {
                try await browser.ask(.post, "/api/weeks/\(date)/headline", in: client).status
            }
            func isHunter() async throws -> Bool {
                try await ming.stickers(in: client).coloured.contains { $0.id == "headline-hunter" }
            }
            #expect(try await seeThrough(now, by: ming) == .notFound)
            #expect(try await seeThrough(before[0], by: Browser()) == .notFound)
            #expect(try await !isHunter())
            #expect(try await seeThrough(before[0], by: ming) == .noContent)
            #expect(try await isHunter())
            #expect(try await seeThrough(before[0], by: ming) == .noContent)
        }
    }
}
