import BadgeRules
import EntryReader
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// The badge of a food they write for the first time, what an entry says that brings nothing, and the foods at the
/// back of the book. These need a real PostgreSQL.
@Suite
struct FoodBadgesTests {
    /// Knows these foods, in the order of the sentence. Each part between two semicolons is a meal. "Yesterday" is
    /// about yesterday, and "dizzy" isn't calm.
    private static let reader = StandIn { words in
        let known = [
            "beef": "beef", "bok choy": "bok-choy", "broth": "broth", "egg": "egg", "garlic": "garlic",
            "melon": "melon", "noodle": "noodles", "rice": "rice", "tea": "tea", "tofu": "tofu", "zebra": "unknown",
        ]
        var reading = EntryReading.nothing
        if words.contains("dizzy") { reading.safety = .dizzyOrShaky }
        for meal in words.split(separator: ";") {
            let found = known.compactMap { word, food in
                meal.range(of: word, options: .caseInsensitive).map { (at: $0, food: food) }
            }.sorted { $0.at.lowerBound < $1.at.lowerBound }
            guard !found.isEmpty || meal.contains("Lunch") else { continue }
            let day: EntryReading.Time.Day = meal.contains("Yesterday") ? .yesterday : .notSaid
            reading.meals.append(
                .init(
                    dish: "", dishIsPlural: false, time: .init(day: day, clock: "", half: .notSaid, part: .notSaid),
                    foods: found.map { .init(words: String(meal[$0.at]), food: $0.food) }))
        }
        return reading
    }

    /// Noon in London on December 1, 2026.
    private static let start = Date(timeIntervalSince1970: 1_796_126_400)

    /// Someone who writes at a time the test says.
    private final class Ming {
        let diary: DatabaseDiary
        var browser: SessionToken
        /// Days after `start`.
        var day: Double = 0
        var everyBadge: FindBadges = { _ in [] }
        var pickBadge: PickBadge = { _ in nil }

        init(_ diary: DatabaseDiary, in browser: SessionToken) {
            self.diary = diary
            self.browser = browser
        }

        var now: Date { start.addingTimeInterval(day * 24 * 60 * 60) }

        /// Writes it and lets it be sorted. Every entry is a minute later than the one before.
        @discardableResult
        func write(_ words: String) async throws -> UUID {
            day += 1 / (24 * 60)
            let writing = Writing(words: words, browser: browser)
            _ = try await diary.save(writing, at: now)
            try await sort(writing.id)
            return writing.id
        }

        func sort(_ entry: UUID) async throws {
            let now = now
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: reader, pickBadge: pickBadge, everyBadge: everyBadge, now: { now })
            #expect(await sorter.processEntry(entry) == .saved)
        }

        func entry(_ id: UUID) async throws -> Entry? {
            try await diary.days(in: browser, at: now)?.days.flatMap(\.entries).first { $0.id == id }
        }

        /// After a right answer in the book.
        func colour(_ badge: String) async throws {
            _ = try await diary.colour(badge, in: browser, from: .gmt, at: now)
        }

        /// The food badge that this sentence brings.
        func food(_ words: String) async throws -> String? {
            try await entry(write(words))?.newFood
        }

        /// What is on the cover, without the hidden badges.
        func stickers() async throws -> [Badges.Coloured]? {
            let hidden = try Book(folder: contentFolder).hidden
            return try await diary.badges(in: browser, at: now)?.coloured.filter { hidden[$0.id] == nil }
        }

        /// The days with a food, such as "2026-12-01: Melon".
        func days(with food: String) async throws -> [String] {
            try await diary.entries(with: food, in: browser, at: now).map { "\($0.date): \($0.words)" }
        }

        /// Every food badge they have, with the words of the entry that brought it.
        func foods() async throws -> [String: String?] {
            let rows = try await diary.postgres.query(
                "SELECT user_badges.badge, words FROM user_badges LEFT JOIN entries ON id = entry_id WHERE kind = 'food'",
                logger: diary.logger
            ).collect().map { try $0.decode((String, String?).self) }
            return Dictionary(uniqueKeysWithValues: rows)
        }
    }

    /// Someone who has written one entry without a food in it.
    private func withMing(_ test: (Ming) async throws -> Void) async throws {
        try await withDiary { diary, invite in
            try await test(try await sitDown(with: invite, in: diary))
        }
    }

    private func sitDown(with invite: InviteCode, in diary: DatabaseDiary) async throws -> Ming {
        let first = Writing(words: "Hello", invite: invite, tickedIn: .gmt)
        let ming = Ming(diary, in: try newBrowser(await diary.save(first, at: Self.start)))
        try await ming.sort(first.id)
        return ming
    }

    private func newInvite(in diary: DatabaseDiary) async throws -> InviteCode {
        let code = InviteCode()
        try await diary.postgres.save(Invite(name: "Lin"), under: code, logger: diary.logger)
        return code
    }

    // MARK: Which one it brings

    @Test
    func eachFoodBringsItsBadgeOnce() async throws {
        try await withMing { (ming: Ming) async throws in
            #expect(try await ming.food("Melon") == "melon")
            #expect(try await ming.food("Melon") == nil)
            // One for each entry, and the other one waits until they write it again.
            #expect(try await ming.food("Melon, tofu and garlic") == "tofu")
            #expect(try await ming.food("Garlic") == "garlic")
            ming.day = 1
            // Broth has no badge, and nobody knows what zebra is.
            #expect(try await ming.food("Broth with zebra") == nil)
            #expect(try await ming.food("Beef noodle broth") == "noodles")
            #expect(try await ming.food("Beef noodle broth") == "meat")
        }
    }

    @Test(arguments: [
        ("Beef noodle soup with an egg and bok choy", ["noodles", "meat", "eggs", "leafy-greens"]),
        ("Egg fried rice, then tea", ["rice", "eggs", "tea"]),
        ("Egg-Fried Rice", ["rice", "eggs"]),
        ("Rice with egg", ["rice", "eggs"]),
        ("🍜 Beef rice, beef noodle", ["rice", "meat", "noodles"]),
        ("Broth, zebra", []),
    ])
    func theFirstFoodOfTheSentenceIsFirst(words: String, badges: [String]) throws {
        let ids = [
            "beef": "beef", "bok choy": "bok-choy", "broth": "broth", "egg": "egg", "noodle": "noodles", "rice": "rice",
            "tea": "tea", "zebra": nil,
        ]
        var foods: [CheckedReading.Food] = []
        for match in words.matches(of: /beef|bok choy|broth|egg|noodle|rice|tea|zebra/.ignoresCase()) {
            let word = String(match.output)
            foods.append(
                .init(
                    food: ids[word.lowercased()] ?? nil, words: word,
                    startsAt: match.range.lowerBound.utf16Offset(in: words)))
        }
        let table = try FoodTable(folder: contentFolder)
        #expect(table.badges(of: foods, in: words) == badges)
        // Claude's words aren't always in the entry. Then each food stands for itself.
        for index in foods.indices { foods[index].startsAt = nil }
        #expect(Set(table.badges(of: foods, in: words)) == Set(badges))
    }

    /// The day they write counts, and not the one they ate it.
    @Test
    func threeADay() async throws {
        try await withMing { (ming: Ming) async throws in
            // Badges of the book don't count.
            for badge in ["iron", "water", "bones"] { try await ming.colour(badge) }
            for food in ["melon", "tofu", "garlic"] { #expect(try await ming.food(food) == food) }
            #expect(try await ming.food("Tea") == nil)
            #expect(try await ming.food("Yesterday rice") == nil)
            ming.day = 1
            #expect(try await ming.food("Yesterday tea") == "tea")
            // It is on yesterday's page, and still one of today's three.
            #expect(try await ming.food("Rice") == "rice")
            #expect(try await ming.food("Egg") == "eggs")
            #expect(try await ming.food("Beef") == nil)
        }
    }

    @Test
    func everyoneHasTheirOwn() async throws {
        try await withMing { (ming: Ming) async throws in
            let lin = try await sitDown(with: newInvite(in: ming.diary), in: ming.diary)
            for food in ["melon", "tofu", "garlic"] {
                #expect(try await lin.food(food) == food)
                #expect(try await ming.food(food) == food)
            }
            (ming.day, lin.day) = (1, 2)
            let rice = try await ming.write("Rice")
            try await lin.write("Rice")
            #expect(try await ming.diary.undo(rice, in: ming.browser, at: ming.now))
            #expect(try await ming.food("Rice") == "rice")
        }
    }

    /// Both kinds from one entry, and only the one with a question waits for an answer.
    @Test
    func aFoodComesBesideTheOtherBadge() async throws {
        try await withMing { (ming: Ming) async throws in
            ming.pickBadge = { _ in BroughtBadge(badge: "iron", food: "beef") }
            let beef = try await ming.write("Beef")
            #expect(try await ming.entry(beef)?.newFood == "meat")
            #expect(try await ming.entry(beef)?.badge?.colouredOn == nil)
            let answer = Answer(entry: beef, badge: "iron", question: "iron-book", choice: "beef", isRight: true)
            #expect(try await ming.diary.save(answer, in: ming.browser, at: ming.now))

            let entries = try await ming.diary.days(in: ming.browser, at: ming.now)?.days.first?.entries
            #expect(entries?.map(\.newFood) == [nil, "meat"])
            #expect(entries?.last?.badge?.colouredOn == "2026-12-01")
            // Undone, the food goes, and what they coloured in stays.
            #expect(try await ming.diary.undo(beef, in: ming.browser, at: ming.now))
            #expect(try await ming.foods() == [:])
            #expect(try await ming.stickers()?.map(\.id) == ["iron"])
        }
    }

    @Test
    func onlySomethingCalmBringsAFood() async throws {
        try await withMing { (ming: Ming) async throws in
            #expect(try await ming.food("Melon, and dizzy") == nil)
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: ming.diary.logger)
            #expect(try await ming.food("Melon") == nil)
            #expect(try await ming.foods() == [:])
        }
    }

    // MARK: What becomes of it

    @Test
    func undoingTakesItBack() async throws {
        try await withMing { (ming: Ming) async throws in
            let melon = try await ming.write("Melon")
            #expect(try await ming.diary.undo(melon, in: ming.browser, at: ming.now))
            #expect(try await ming.foods() == [:])
            #expect(try await ming.food("Melon") == "melon")

            // One from an older entry is theirs for good.
            let older = try await ming.write("Tofu")
            try await ming.write("Garlic")
            #expect(try await ming.diary.undo(older, in: ming.browser, at: ming.now))
            #expect(try await ming.foods() == ["melon": "Melon", "tofu": nil, "garlic": "Garlic"])
            ming.day = 1
            #expect(try await ming.food("Tofu") == nil)
        }
    }

    /// Pressed while the entry is just being saved, it waits for that. Otherwise the badge would stay behind.
    @Test
    func undoingWaitsForTheBadge() async throws {
        try await withMing { (ming: Ming) async throws in
            let (diary, browser, now) = (ming.diary, ming.browser, ming.now)
            let melon = Writing(words: "Melon", browser: browser)
            _ = try await diary.save(melon, at: now)
            let undone = Mutex<Task<Bool, any Error>?>(nil)
            ming.pickBadge = { _ in
                undone.withLock { $0 = Task { try await diary.undo(melon.id, in: browser, at: now) } }
                try await Task.sleep(for: .milliseconds(100))
                return nil
            }
            try await ming.sort(melon.id)
            #expect(try await undone.withLock { $0 }?.value == true)
            #expect(try await ming.foods() == [:])
        }
    }

    @Test
    func anotherSentenceKeepsTheBadge() async throws {
        try await withMing { (ming: Ming) async throws in
            let entry = try await ming.write("Melon")
            #expect(
                try await ming.diary.edit(entry, making: .init(words: "Tofu"), in: ming.browser, at: ming.now) == false)
            try await ming.sort(entry)
            #expect(try await ming.foods() == ["melon": "Melon"])
            // One that brought none before can bring one now, also when its other badge is coloured in.
            ming.pickBadge = { _ in BroughtBadge(badge: "water", food: nil) }
            let hello = try await ming.write("Hello again")
            try await ming.colour("water")
            #expect(
                try await ming.diary.edit(hello, making: .init(words: "Tofu"), in: ming.browser, at: ming.now) == false)
            try await ming.sort(hello)
            #expect(try await ming.entry(hello)?.newFood == "tofu")
        }
    }

    /// The badge of the earlier day stays, whichever side it is on.
    @Test
    func signingInKeepsTheEarlierDay() async throws {
        try await withMing { (ming: Ming) async throws in
            let account = GoogleAccount(id: "1", email: "ming@example.com")
            guard case .signedIn(let phone, _) = try await ming.diary.signIn(
                account, in: ming.browser, with: nil, at: ming.now)
            else { return #expect(Bool(false)) }
            ming.browser = phone
            ming.day = 2
            try await ming.write("Melon at home")

            ming.day = 1
            let trial = Writing(words: "Melon away", invite: try await newInvite(in: ming.diary), tickedIn: .gmt)
            let computer = Ming(ming.diary, in: try newBrowser(await ming.diary.save(trial, at: ming.now)))
            computer.day = 1
            try await computer.sort(trial.id)
            try await computer.write("Tofu")
            _ = try await ming.diary.signIn(account, in: computer.browser, with: nil, at: ming.now)

            #expect(try await ming.foods() == ["melon": "Melon away", "tofu": "Tofu"])
            ming.day = 3
            #expect(try await ming.food("Melon") == nil)
            #expect(try await ming.stickers()?.map(\.id) == ["melon", "tofu"])
        }
    }

    // MARK: In the book

    @Test
    func aFoodIsAStickerWithItsWords() async throws {
        try await withMing { (ming: Ming) async throws in
            try await ming.write("Melon")
            ming.day = 1
            // One entry with two meals: yesterday’s melon brings one badge, and today’s tofu another.
            ming.pickBadge = { _ in .init(badge: "water", food: "melon") }
            let entry = "Yesterday melon; tofu"
            try await ming.write(entry)
            try await ming.colour("water")
            #expect(
                try await ming.stickers() == [
                    .init(id: "melon", date: "2026-12-01", broughtBy: .init(date: "2026-12-01", words: "Melon")),
                    .init(id: "tofu", date: "2026-12-02", broughtBy: .init(date: "2026-12-02", words: entry)),
                    .init(id: "water", date: "2026-12-02", broughtBy: .init(date: "2026-12-01", words: entry)),
                ])
        }
    }

    @Test
    func theBackKnowsTheLatestDaysWithAFood() async throws {
        try await withMing { (ming: Ming) async throws in
            let lin = try await sitDown(with: newInvite(in: ming.diary), in: ming.diary)
            try await lin.write("Rice for Lin")
            #expect(try await ming.days(with: "rice") == [])

            // In one entry, two meals on the same day are one line, and two days are two.
            try await ming.write("Rice; rice and tea")
            ming.day = 2
            let two = "Yesterday rice; rice"
            try await ming.write(two)
            #expect(
                try await ming.days(with: "rice") == [
                    "2026-12-03: \(two)", "2026-12-02: \(two)", "2026-12-01: Rice; rice and tea",
                ])
            #expect(try await ming.days(with: "tea") == ["2026-12-01: Rice; rice and tea"])
            // Bok choy is one of the leafy greens.
            let greens = try await ming.write("Bok choy")
            #expect(try await ming.days(with: "leafy-greens") == ["2026-12-03: Bok choy"])
            _ = try await ming.diary.edit(greens, making: .init(words: "Bok choy, tea"), in: ming.browser, at: ming.now)
            try await ming.sort(greens)
            #expect(try await ming.days(with: "leafy-greens") == ["2026-12-03: Bok choy, tea"])

            // Four are enough.
            for day in 3...5 {
                ming.day = Double(day)
                try await ming.write("Rice \(day)")
            }
            #expect(
                try await ming.days(with: "rice") == [
                    "2026-12-06: Rice 5", "2026-12-05: Rice 4", "2026-12-04: Rice 3", "2026-12-03: \(two)",
                ])
            #expect(try await lin.days(with: "rice") == ["2026-12-01: Rice for Lin"])

            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: ming.diary.logger)
            #expect(try await ming.days(with: "rice") == [])
        }
    }

    /// "I don't eat this"
    @Test
    func aFoodCanBeLeftOut() async throws {
        try await withGoogle { client, config, google in
            let ming = GoogleAccount(id: "1001", email: "ming@example.com")
            let lin = GoogleAccount(id: "1002", email: "lin@example.com")
            var browsers: [Browser] = []
            for account in [ming, lin] {
                var browser = Browser(invite: try await newCode(["Someone"], config: config))
                _ = try await browser.signIn(as: account, at: google, in: client)
                browsers.append(browser)
            }
            let browser = browsers[0]
            func mark(_ food: String, _ isLeftOut: Bool) async throws -> HTTPResponse.Status {
                try await browser.ask(
                    .patch, "/api/badges/\(food)", body: #"{"leftOut": \#(isLeftOut)}"#, in: client
                ).status
            }
            for food in ["fish", "nuts", "fish"] { #expect(try await mark(food, true) == .noContent) }
            #expect(try await browser.stickers(in: client).leftOut == ["nuts", "fish"])
            #expect(try await browsers[1].stickers(in: client).leftOut == [])
            #expect(try await mark("nuts", false) == .noContent)
            #expect(try await browser.stickers(in: client).leftOut == ["fish"])
            // Neither a page of the book nor a food that has no badge.
            for other in ["iron", "bok-choy"] {
                #expect(try await mark(other, true) == .notFound)
                #expect(try await browser.ask(.get, "/api/foods/\(other)", in: client).status == .notFound)
            }

            // Someone who writes it all the same has its badge like everyone else.
            try await run(
                "INSERT INTO user_badges (user_id, badge, kind, day) SELECT id, 'fish', 'food', '2026-12-01' FROM users",
                config: config)
            #expect(try await browser.stickers(in: client).leftOut == [])
            #expect(try await browser.stickers(in: client).coloured.map(\.id) == ["fish"])
        }
    }

    // MARK: What else the page says

    /// "20 more to learn from this bowl"
    @Test
    func onlyTheFirstEntrySaysHowMuchMoreThereIs() async throws {
        try await withDiary { diary, invite in
            _ = try await sitDown(with: newInvite(in: diary), in: diary)
            let bowl = Writing(words: "Beef noodle broth", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(bowl, at: Self.start))
            let ming = Ming(diary, in: browser)
            ming.everyBadge = { entry in
                (entry.meals == [["tea"]] ? ["water"] : ["iron", "water", "fats", "bones", "iron"])
                    .map { .init(badge: $0, food: nil) }
            }
            ming.pickBadge = { _ in BroughtBadge(badge: "iron", food: "beef") }
            // One of the four is coloured in, and one just came.
            _ = try await diary.colour("bones", in: browser, from: .gmt, at: Self.start)
            try await ming.sort(bowl.id)
            #expect(try await ming.entry(bowl.id)?.moreToLearn == 2)

            _ = try await diary.edit(bowl.id, making: .init(words: "Tea"), in: browser, at: Self.start)
            try await ming.sort(bowl.id)
            #expect(try await ming.entry(bowl.id)?.moreToLearn == 1)

            let second = try await ming.write("Beef")
            #expect(try await ming.entry(second)?.moreToLearn == nil)
            #expect(try await ming.entry(bowl.id)?.moreToLearn == nil)
        }
    }

    /// Without a meal, there is no dish that could teach more.
    @Test
    func aFirstEntryWithoutAMealSaysNothing() async throws {
        try await withDiary { diary, invite in
            let hello = Writing(words: "Hello", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(hello, at: Self.start))
            let ming = Ming(diary, in: browser)
            ming.everyBadge = { _ in [.init(badge: "iron", food: nil)] }
            try await ming.sort(hello.id)
            #expect(try await ming.entry(hello.id)?.moreToLearn == 0)
        }
    }

    @Test
    func thePageHearsTheSmallFactOrTheNextPage() async throws {
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Hello", start: Start(), in: client).session
            func latest() async throws -> DiaryDay.Entry? { try await ming.days(in: client)?.first?.entries.last }

            // Their first line brought a hidden badge. When they have that one already, it leads on.
            #expect(try await latest()?.next == nil)
            try await run("UPDATE user_badges SET entry_id = NULL", config: config)

            #expect(try await latest()?.more == nil)
            var next = try #require(try await latest()?.next)
            #expect(next.id == "vegetables-and-fruits" && next.name == "Vegetables and fruits")
            #expect(!next.summary.isEmpty)
            #expect(try await ming.answerInTheBook("vegetables-and-fruits", "spinach", in: client).right)
            next = try #require(try await latest()?.next)
            #expect(next.id == "grain-foods")
            // Not while it waits, not when it sounds serious, and not beside a badge.
            for change: PostgresQuery in [
                "UPDATE entries SET state = 'waiting'",
                "UPDATE entries SET state = 'sorted', safety = \(EntryReading.Safety.dizzyOrShaky.rawValue)",
                "UPDATE entries SET safety = \(EntryReading.Safety.allClear.rawValue), badge = 'iron'",
            ] {
                try await run(change, config: config)
                #expect(try await latest()?.next == nil)
            }

            // For a vague one, the page asks what was in it.
            _ = try await ming.write("Lunch", in: client)
            #expect(try await latest()?.next == nil)

            _ = try await ming.write("Melon", in: client)
            let melon = try #require(try await latest())
            #expect(melon.newFood?.name == "Melon" && melon.newFood?.fact.contains("pumpkins") == true)
            #expect(melon.next == nil && melon.more == nil)

            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            let entries = try #require(try await ming.days(in: client)?.first?.entries)
            #expect(entries.allSatisfy { $0.newFood == nil && $0.next == nil && $0.more == nil })
        }
    }
}
