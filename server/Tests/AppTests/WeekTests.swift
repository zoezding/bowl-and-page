import API
import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// The one that each week ends with.
@Suite
struct HeadlinesTests {
    /// Nothing keeps them from dating an entry before 1970, where the time of a computer goes below zero.
    @Test(arguments: ["2026-12-28", "1969-12-01", "1899-12-25"])
    func everyWeekKeepsItsOwn(first: String) throws {
        let headlines = try Headlines(folder: contentFolder, book: Book(folder: contentFolder))
        let start = try #require(moment(on: first, at: 0, in: .gmt))
        let mondays = (0...12).map { day(of: start.addingTimeInterval(Double($0) * 7 * 24 * 60 * 60), in: .gmt) }
        let words = mondays.compactMap { headlines.headline(ofWeekFrom: $0)?.words }
        #expect(words.count == 13 && Set(words).count == 12 && words[0] == words[12])
    }

    @Test
    func theHeadlineInThePicture() throws {
        let headlines = try Headlines(folder: contentFolder, book: Book(folder: contentFolder))
        let radishes = try #require(headlines.headline(ofWeekFrom: "2027-01-04"))
        #expect(radishes.words == "Radishes cut the risk by a quarter" && radishes.question == "From what, to what?")
        #expect(radishes.answer == "From 8 in 1,000 to 6 in 1,000. A quarter is right, and so is 2 fewer in every 1,000.")
        #expect(radishes.link == .init(to: "/almanac/big-or-small-risk", name: "Big or small risk"))
    }
}

/// What code makes of a week, and the sentences about it.
@Suite
struct WeekFactsTests {
    let questions: QuestionPicker
    let sentences: WeekSentences

    init() throws {
        let book = try Book(folder: contentFolder)
        questions = try QuestionPicker(folder: contentFolder, book: book)
        sentences = WeekSentences(book: book, questions: questions)
    }

    /// An entry with one meal. Claude gives the dish in lower case.
    func meal(_ time: String, _ dish: String, _ foods: String..., full: Bool = false) -> Week.Entry {
        let foods = foods.map { Week.Food(id: $0, words: $0) }
        return .init(words: dish, time: time, meals: [.init(dish: dish, time: time, foods: foods, keptThemFull: full)])
    }

    /// One that is over. Days that aren't here have no entry.
    func week(_ days: [Week.Entry]...) -> Week {
        let dates = daysOfWeek(with: "2026-01-05")!
        return Week(
            days: dates.indices.map { .init(date: dates[$0], entries: $0 < days.count ? days[$0] : []) }, isOver: true)
    }

    private func counts(_ week: Week) -> String? {
        WeekFacts(week, questions: questions).flatMap(sentences.counts)?.map(\.words).joined()
    }

    private func notice(_ week: Week) -> String? {
        WeekFacts(week, questions: questions)
            .flatMap(sentences.notice).map { "\($0.question) \($0.from) (\($0.about))" }
    }

    // MARK: The two weeks in the pictures

    /// `week-web.webp`
    var mine: Week {
        week(
            [meal("12:30", "rice with egg and spinach", "rice", "egg", "spinach")],
            [
                meal("8:20", "avocado toast", "avocado", "bread"),
                meal("18:40", "greens and tofu", "greens", "tofu", "sesame-oil"),
            ],
            [meal("15:30", "bubble tea", "bubble-tea"), meal("19:00", "steak and eggs", "beef", "egg")],
            [
                meal("8:00", "toast with butter and jam", "bread", "butter", "jam", "black-coffee"),
                meal("12:10", "beef noodle soup", "beef", "noodles", "egg", "bok-choy"),
                meal("18:00", "lentil soup", "lentils", "tomato", full: true),
            ],
            [meal("8:00", "oatmeal", "oatmeal", "nuts", "honey", "tea", full: true)],
            [meal("9:10", "eggs on toast", "egg", "bread", "juice")]
        )
    }

    /// Greens and bread are there on as many days, and the greens came first.
    @Test
    func theWeekInThePictures() {
        #expect(
            counts(mine) == """
                Eggs turned up on four days and leafy greens on three. Protein foods were there on six, grain foods on \
                five, vegetables and fruits on three.
                """)
        #expect(
            notice(mine) == """
                Every breakfast you wrote down had bread or oats. How do you feel by mid-morning? From Tuesday’s \
                avocado toast, Thursday’s toast with butter and jam, Friday’s oatmeal and Saturday’s eggs on toast. \
                (mornings)
                """)
    }

    /// Whoever isn't signed in sees `content/example-week.json`. It looks like an answer of ours, so it has to say
    /// what code would say about that week.
    @Test
    func theExampleSaysWhatCodeWould() throws {
        let file = try Data(contentsOf: contentFolder.appending(path: "example-week.json"))
        let example = try JSONDecoder().decode(Components.Schemas.Week.self, from: file)
        #expect(example.days.map(\.date) == daysOfWeek(with: "2027-01-04") && example.weeks.isEmpty)
        #expect(example.tooFew == nil && example.stopped == nil)

        let allFoods = try readContent("foods.json", in: contentFolder, as: [FoodFacts].self)
        let book = try Book(folder: contentFolder)
        for badge in example.days.flatMap(\.badges) { #expect(book.section(badge.id)?.name == badge.name) }
        let days = try example.days.map { day in
            try day.entries.map { entry in
                let kept = entry.feelings.first { $0.words.hasPrefix("still full") }?.after
                #expect(kept.map { entry.words.lowercased().contains($0) } ?? true, "\(entry.words)")
                let foods = try entry.meals.flatMap(\.foods).map { food in
                    #expect(food.name == food.badge.flatMap { sentences.names[$0] })
                    let known = allFoods.first { $0.badge == food.badge && $0.group.section == food.group }
                    return try #require(known, "\(entry.words)").id
                }
                let meal = Week.Meal(
                    dish: kept ?? "", time: entry.time, foods: foods.map { .init(id: $0, words: "") },
                    keptThemFull: kept != nil)
                return Week.Entry(words: entry.words, time: entry.time, meals: [meal])
            }
        }
        let week = Week(days: zip(example.days, days).map { .init(date: $0.date, entries: $1) }, isOver: true)
        let facts = try #require(WeekFacts(week, questions: questions))
        #expect(sentences.counts(facts) == example.counts)
        #expect(sentences.notice(facts) == example.notice)
    }

    /// Each of these can be tapped.
    @Test
    func theWordsThatAreAboutAFood() throws {
        let pieces = try #require(WeekFacts(mine, questions: questions).flatMap(sentences.counts)).filter { $0.about != nil }
        #expect(pieces.map(\.words) == ["Eggs", "leafy greens", "Protein foods", "grain foods", "vegetables and fruits"])
        #expect(pieces.map(\.about) == ["eggs", "leafy-greens", "protein-foods", "grain-foods", "vegetables-and-fruits"])
    }

    // MARK: Enough to say something

    @Test
    func twoDaysNameNoPattern() throws {
        let beans = [
            meal("8:00", "beans on toast", "beans", "bread", full: true), meal("18:00", "chili", "beans", full: true),
        ]
        let two = try #require(WeekFacts(week(beans, [], beans), questions: questions))
        #expect(sentences.tooFew(two)?.hasPrefix("Two days on this page. That’s not enough") == true)
        #expect(sentences.counts(two) == nil && sentences.notice(two) == nil)
        let one = try #require(WeekFacts(week([], beans), questions: questions))
        #expect(sentences.tooFew(one)?.hasPrefix("One day on this page. That’s not enough") == true)

        let three = try #require(WeekFacts(week(beans, [], beans, beans), questions: questions))
        #expect(sentences.tooFew(three) == nil)
        #expect(sentences.counts(three) != nil && sentences.notice(three) != nil)
        // A day counts with anything on it.
        let slept = Week.Entry(words: "Slept badly", time: "7:00")
        let mixed = try #require(WeekFacts(week([slept], beans, beans), questions: questions))
        #expect(sentences.tooFew(mixed) == nil)
        #expect(sentences.counts(mixed)?.map(\.words).joined().hasSuffix("were there on two days, grain foods on two.") == true)
        #expect(counts(week([slept], [slept], [slept])) == nil)
    }

    /// Before the first Monday, it's the week that goes on.
    @Test
    func theFirstWeekOnlyShowsWhatTheyWrote() throws {
        let toast = [meal("8:00", "toast", "bread")]
        func says(_ days: [Week.Entry]...) throws -> String? {
            var first = week()
            for (place, entries) in days.enumerated() { first.days[place].entries = entries }
            first.isOver = false
            let facts = try #require(WeekFacts(first, questions: questions))
            #expect(sentences.counts(facts) == nil && sentences.notice(facts) == nil)
            return sentences.tooFew(facts)
        }
        #expect(try says() == "Nothing on this page yet. Meals land here as you write them.")
        #expect(try says(toast)?.hasPrefix("One day on this page so far. That’s not enough") == true)
        #expect(try says(toast, toast)?.hasPrefix("Two days on this page so far. That’s not enough") == true)
        #expect(try says(toast, toast, toast) == nil)
    }

    @Test
    func aPatternHasThreeMeals() {
        let chili = [meal("18:00", "chili", "beans", full: true)]
        #expect(notice(week(chili, chili, [meal("18:00", "chili", "beans")])) == nil)
        #expect(notice(week(chili, chili + chili)) == nil, "Two days")
        #expect(
            notice(week(chili, chili + chili, [meal("12:00", "", "rice")])) == """
                You stayed full after three meals with beans or lentils. Does it happen again? From Monday’s chili, \
                Tuesday’s chili and Tuesday’s chili. (beans-and-lentils)
                """)
        // The coffee is in all of them, and so is the rice. But neither has much that keeps anyone full.
        let lunch = [meal("12:00", "", "coffee", "rice", "egg", full: true)]
        #expect(notice(week(lunch, lunch, lunch))?.hasPrefix("You stayed full after three meals with eggs. ") == true)
        // The one with the most meals.
        let both = [meal("18:00", "chili with an egg", "egg", "beans", full: true)]
        #expect(notice(week(both, both, both, chili))?.contains("four meals with beans or lentils") == true)
        #expect(notice(week(both, both, both))?.contains("three meals with eggs") == true)
    }

    @Test
    func everyBreakfastMeansEveryOne() {
        let toast = [meal("8:00", "toast", "bread")]
        let oats = [meal("10:59", "oatmeal", "oatmeal")]
        #expect(notice(week(toast, toast, toast))?.hasPrefix("Every breakfast you wrote down had bread. ") == true)
        #expect(notice(week(toast, oats, toast))?.hasPrefix("Every breakfast you wrote down had bread or oats. ") == true)
        #expect(notice(week(toast, toast, [meal("11:00", "toast", "bread")])) == nil, "Two mornings")
        #expect(notice(week(toast, toast, toast, [meal("8:00", "coffee", "coffee")])) == nil)
        #expect(notice(week(toast, toast, toast, [meal("8:00", "congee", "rice")])) != nil, "Two foods")
        #expect(notice(week(toast, oats, toast, [meal("8:00", "congee", "rice")])) == nil, "Three foods")
        // One of the two that morning is enough, and so is a snack in the night.
        let coffeeFirst = [meal("7:00", "coffee", "coffee"), meal("9:00", "bagel", "bread")]
        #expect(notice(week(toast, toast, coffeeFirst))?.contains("Wednesday’s bagel") == true)
        #expect(notice(week(toast, toast, toast, [meal("3:00", "chips", "chips")])) != nil)

        // Not for whoever this matters to.
        let chili = [meal("18:00", "chili", "beans", full: true)]
        var onlyToast = week(toast, toast, toast)
        var withChili = week(toast + chili, toast + chili, toast + chili)
        onlyToast.healthNotes = [.allergy]
        #expect(notice(onlyToast) != nil)
        onlyToast.healthNotes = [.diabetes]
        withChili.healthNotes = [.diabetes]
        #expect(notice(onlyToast) == nil)
        #expect(notice(withChili)?.contains("beans or lentils") == true)
    }

    // MARK: What isn't said

    @Test
    func nothingSeriousIsCounted() {
        var week = week([meal("8:00", "toast", "bread")], [meal("8:00", "toast", "bread")], [meal("8:00", "toast", "bread")])
        #expect(WeekFacts(week, questions: questions) != nil)
        week.areBadgesStopped = true
        #expect(WeekFacts(week, questions: questions) == nil)
        week.areBadgesStopped = false
        // What can't be quoted counts, but no question is about it.
        week.days[1].entries[0].canBeQuoted = false
        #expect(counts(week) != nil && notice(week) == nil)
        week.days[1].entries[0].canBeCounted = false
        #expect(WeekFacts(week, questions: questions) == nil)
    }

    /// "Chips on five days" would sound like a judgement, and coffee isn't food for a pattern.
    @Test
    func onlyFoodsOfTheThreeGroups() {
        let day = [meal("15:00", "", "chips", "chocolate", "coffee", "pop")]
        #expect(counts(week(day, day, day, day, day)) == nil)
        #expect(counts(week(day + [meal("12:00", "", "rice")], day, day)) == "Grain foods were there on one day.")
    }

    @Test
    func theyListedOnlyFoods() {
        var lunch = meal("12:00", "", "beans", full: true)
        lunch.meals[0].foods[0].words = "Black beans"
        var unknown = lunch
        unknown.meals[0].foods[0].words = ""
        #expect(notice(week([lunch], [unknown], [lunch]))?.contains("Monday’s black beans, Tuesday’s beans and") == true)
    }

    // MARK: Dates

    @Test
    func aWeekStartsOnMonday() {
        let week = ["2025-12-29", "2025-12-30", "2025-12-31", "2026-01-01", "2026-01-02", "2026-01-03", "2026-01-04"]
        for day in week { #expect(daysOfWeek(with: day) == week) }
        #expect(daysOfWeek(with: "2026-01-05")?.first == "2026-01-05")
        for wrong in ["2026-02-30", "2026-1-5", "latest", ""] { #expect(daysOfWeek(with: wrong) == nil) }
    }
}

/// A week of a diary. These need a real PostgreSQL.
@Suite
struct WeekTests {
    /// Finds the foods, "at noon", "yesterday", "still full at 5:00", "hungry at 5:00", "slept badly", "sleepy", "heavy"
    /// and a few serious things.
    static let reader = StandIn { words in
        var reading = EntryReading.nothing
        if words.contains("barely ate") { reading.safety = .restricting }
        if words.contains("dizzy") { reading.safety = .dizzyOrShaky }
        if words.contains("diabetes") { reading.healthNotes = [.diabetes] }
        func time(_ clock: Substring = "") -> EntryReading.Time {
            .init(
                day: words.contains("yesterday") ? .yesterday : .notSaid, clock: String(clock),
                half: clock.isEmpty ? .notSaid : .pm, part: .notSaid)
        }
        let noon = time(words.contains("at noon") ? "12:00" : "")
        let foods = ["beans", "rice", "bread", "oatmeal", "butter"].filter { words.contains($0) }
        if !foods.isEmpty {
            let dish = words.contains("soup") ? "bean soup" : ""
            reading.meals = [
                .init(dish: dish, dishIsPlural: false, time: noon, foods: foods.map { .init(words: $0, food: $0) })
            ]
        }
        if let felt = words.firstMatch(of: /(still full|hungry) at (\d+:\d\d)/) {
            let kind: EntryReading.Feeling.Kind = felt.1 == "hungry" ? .hungry : .full
            reading.feelings.append(.init(words: String(felt.0), kind: kind, meal: 1, time: time(felt.2)))
        }
        let feelings: [(String, EntryReading.Feeling.Kind)] = [
            ("slept badly", .sleptBadly), ("sleepy", .tired), ("heavy", .other),
        ]
        for (feeling, kind) in feelings where words.contains(feeling) {
            reading.feelings.append(.init(words: feeling, kind: kind, meal: 0, time: time()))
        }
        return reading
    }

    /// Someone in Toronto with an account, who writes at a time the test says.
    struct Ming {
        let diary: DatabaseDiary
        let browser: SessionToken

        static func now(_ date: String, _ clock: String) throws -> Date {
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let minutes = try #require(minutes(onTheClock: clock))
            return try #require(moment(on: date, at: minutes, in: toronto))
        }

        @discardableResult
        func write(_ words: String, _ date: String, _ clock: String, isSorted: Bool = true) async throws -> UUID {
            let now = try Self.now(date, clock)
            let writing = Writing(words: words, browser: browser)
            _ = try await diary.save(writing, at: now)
            guard isSorted else { return writing.id }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, now: { now })
            #expect(await sorter.processEntry(writing.id) == .saved)
            return writing.id
        }

        /// - Parameter now: Monday, January 12, unless the test says something else.
        func week(_ date: String? = nil, now: (date: String, clock: String) = ("2026-01-12", "08:00")) async throws -> Week? {
            try await diary.week(with: date, in: browser, at: Self.now(now.date, now.clock))
        }

        /// On how many days something turned up, and the question. Nil when a week has none.
        func says() async throws -> (counts: String?, notice: String?) {
            let book = try Book(folder: contentFolder)
            let questions = try QuestionPicker(folder: contentFolder, book: book)
            let sentences = WeekSentences(book: book, questions: questions)
            guard let facts = try await week().flatMap({ WeekFacts($0, questions: questions) }) else { return (nil, nil) }
            return (
                sentences.counts(facts)?.map(\.words).joined(),
                sentences.notice(facts).map { "\($0.question) \($0.from)" }
            )
        }
    }

    /// The first entry is from the last day of 2025.
    func withMing(_ test: (Ming) async throws -> Void) async throws {
        try await withDiary { diary, invite in
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let first = Writing(words: "Hello", invite: invite, tickedIn: toronto)
            let browser = try newBrowser(await diary.save(first, at: Ming.now("2025-12-31", "12:00")))
            try await diary.postgres.query("UPDATE users SET google_id = '1001', expires_at = NULL", logger: diary.logger)
            try await diary.postgres.query("UPDATE entries SET state = 'sorted'", logger: diary.logger)
            try await test(Ming(diary: diary, browser: browser))
        }
    }

    // MARK: From the diary to the sentences

    @Test
    func aWeekOfTheirs() async throws {
        try await withMing { ming in
            try await ming.write("bean soup with beans at noon, still full at 3:00", "2026-01-05", "15:10")
            try await ming.write("slept badly", "2026-01-06", "07:05")
            try await ming.write("beans and rice at noon, still full at 9:15", "2026-01-06", "21:20")
            let sunday = try await ming.write("bean soup with beans at noon, still full at 2:30", "2026-01-11", "20:00")
            _ = try await ming.diary.colour(
                "grain-foods", in: ming.browser, from: .gmt, at: Ming.now("2026-01-06", "19:00"))

            let week = try #require(try await ming.week())
            #expect(week.isOver && !week.areBadgesStopped && week.healthNotes == [])
            #expect(week.weeks == ["2026-01-05", "2025-12-29"])
            #expect(week.days.map(\.date) == daysOfWeek(with: "2026-01-05"))
            #expect(week.days.map(\.entries.count) == [1, 2, 0, 0, 0, 0, 1])
            #expect(week.days[1].badges == ["grain-foods"] && week.days[0].badges == [])
            #expect(
                week.days[0].entries == [
                    .init(
                        words: "bean soup with beans at noon, still full at 3:00", time: "12:00",
                        meals: [
                            .init(
                                dish: "bean soup", time: "12:00", foods: [.init(id: "beans", words: "beans")],
                                keptThemFull: true)
                        ],
                        feelings: [
                            .init(
                                words: "still full at 3:00", time: "15:00", meal: .init(dish: "bean soup", food: "beans"))
                        ])
                ])
            #expect(week.days[1].entries.map(\.time) == ["7:05", "12:00"])
            #expect(week.days[1].entries[0].feelings == [.init(words: "slept badly", time: "7:05")])

            var said = try await ming.says()
            #expect(
                said.counts == """
                    Beans and lentils turned up on three days. Protein foods were there on three, grain foods on one.
                    """)
            #expect(
                said.notice == """
                    You stayed full after three meals with beans or lentils. Does it happen again? From Monday’s bean \
                    soup, Tuesday’s beans and Sunday’s bean soup.
                    """)

            // Nothing of this is saved, so an entry that is gone is out of it.
            #expect(try await ming.diary.undo(sunday, in: ming.browser, at: Ming.now("2026-01-12", "09:00")))
            #expect(try await ming.week()?.days[6].entries == [])
            said = try await ming.says()
            #expect(said.counts == nil && said.notice == nil)

            // The same goes for one with other words.
            let rice = try await ming.write("rice at noon, still full at 2:30", "2026-01-11", "20:00")
            said = try await ming.says()
            #expect(said.counts == "Protein foods were there on two days, grain foods on two." && said.notice == nil)
            let change = EntryChange(words: "beans")
            _ = try await ming.diary.edit(rice, making: change, in: ming.browser, at: Ming.now("2026-01-12", "09:00"))
            #expect(try await ming.week()?.days[6].entries.map(\.words) == ["beans"])
            #expect(try await ming.says().counts == nil, "Not read yet")
        }
    }

    /// It has to be two hours later. "Full" right after a meal only says that they ate.
    @Test
    func howLongAMealKeptThemFull() async throws {
        try await withMing { ming in
            try await ming.write("beans at noon, still full at 1:59", "2026-01-05", "20:00")
            try await ming.write("beans at noon, still full at 2:00", "2026-01-06", "20:00")
            try await ming.write("beans at noon, hungry at 5:00", "2026-01-07", "20:00")
            let meals = try await ming.week()?.days.flatMap(\.entries).flatMap(\.meals)
            #expect(meals?.map(\.keptThemFull) == [false, true, false])
        }
    }

    // MARK: Which week, and which day

    @Test
    func aWeekGoesFromMondayToSundayWhereTheyAre() async throws {
        try await withMing { ming in
            try await ming.write("rice", "2026-01-04", "23:50")
            try await ming.write("bread", "2026-01-05", "00:10")
            try await ming.write("beans", "2026-01-11", "23:50")
            // Written on Monday, but about Sunday.
            try await ming.write("oatmeal yesterday", "2026-01-12", "00:10")

            func words(_ date: String) async throws -> [[String]]? {
                try await ming.week(date)?.days.map { $0.entries.map(\.words) }.filter { !$0.isEmpty }
            }
            #expect(try await words("2026-01-04") == [["Hello"], ["rice"]])
            #expect(try await words("2026-01-05") == [["bread"], ["oatmeal yesterday", "beans"]])
            #expect(try await words("2026-01-11") == words("2026-01-05"))
            #expect(try await words("2026-01-12") == [], "It goes on")
        }
    }

    @Test
    func theLatestWeekIsOneThatIsOver() async throws {
        try await withMing { ming in
            // Their first week isn't over yet.
            let first = try #require(try await ming.week(now: ("2026-01-04", "23:59")))
            #expect(!first.isOver && first.weeks == [] && first.days[0].date == "2025-12-29")
            #expect(first.days.map(\.entries.count) == [0, 0, 1, 0, 0, 0, 0])
            let monday = try #require(try await ming.week(now: ("2026-01-05", "00:00")))
            #expect(monday.isOver && monday.weeks == ["2025-12-29"] && monday.days == first.days)

            // Weeks without an entry aren't there, except the one that goes on.
            #expect(try await ming.week()?.days[0].date == "2025-12-29")
            #expect(try await ming.week("2026-01-07") == nil)
            let running = try #require(try await ming.week("2026-01-14"))
            #expect(!running.isOver && running.days[0].date == "2026-01-12" && running.weeks == ["2025-12-29"])
            for date in ["2026-01-19", "2026-02-30", "yesterday"] { #expect(try await ming.week(date) == nil) }
        }
    }

    // MARK: Hard times

    @Test
    func whileBadgesAreStoppedThereAreOnlyWords() async throws {
        try await withMing { ming in
            for day in ["2026-01-05", "2026-01-06", "2026-01-07"] {
                try await ming.write("beans and bread at noon, still full at 5:00", day, "20:00")
            }
            _ = try await ming.diary.colour(
                "grain-foods", in: ming.browser, from: .gmt, at: Ming.now("2026-01-06", "19:00"))
            var said = try await ming.says()
            #expect(said.counts != nil && said.notice != nil)

            try await ming.write("barely ate", "2026-01-12", "07:00")
            let week = try #require(try await ming.week())
            #expect(week.areBadgesStopped)
            #expect(week.days.map(\.entries.count) == [1, 1, 1, 0, 0, 0, 0])
            #expect(week.days.flatMap(\.entries).allSatisfy { $0.meals.isEmpty && $0.feelings.isEmpty })
            #expect(week.days.flatMap(\.badges) == [])
            said = try await ming.says()
            #expect(said.counts == nil && said.notice == nil)

            // Back on. The week after has the hard entry in it, so nothing there is counted.
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: ming.diary.logger)
            #expect(try await ming.says().counts != nil)
            let hard = try #require(try await ming.week("2026-01-12", now: ("2026-01-19", "08:00")))
            #expect(hard.isOver && !hard.areBadgesStopped)
            #expect(hard.days[0].entries.map(\.canBeCounted) == [false])
        }
    }

    @Test
    func whatIsNotReadOrNotCalm() async throws {
        try await withMing { ming in
            for day in ["2026-01-05", "2026-01-06", "2026-01-07"] {
                try await ming.write("beans at noon, still full at 5:00", day, "17:10")
            }
            // On a day with something serious, no question is about what they ate.
            let dizzy = try await ming.write("dizzy", "2026-01-07", "18:00")
            var said = try await ming.says()
            #expect(said.counts != nil && said.notice == nil)
            _ = try await ming.diary.undo(dizzy, in: ming.browser, at: Ming.now("2026-01-07", "18:01"))
            #expect(try await ming.says().notice != nil)

            // We don't know what it says yet.
            try await ming.write("beans", "2026-01-08", "12:00", isSorted: false)
            said = try await ming.says()
            #expect(said.counts == nil && said.notice == nil)
            #expect(try await ming.week()?.days[3].entries.map(\.words) == ["beans"])
        }
    }

    @Test
    func whatTheyMentionedComesAlong() async throws {
        try await withMing { ming in
            try await ming.write("bread, and I have diabetes", "2025-12-31", "18:00")
            try await ming.write("rice", "2026-01-05", "12:00")
            #expect(try await ming.week()?.healthNotes == [.diabetes])
        }
    }

    // MARK: The question in Today

    /// Until their Sunday is over, and only from last week.
    @Test
    func theQuestionStaysUntilSunday() async throws {
        try await withMing { ming in
            for date in ["2026-01-05", "2026-01-06", "2026-01-11"] {
                try await ming.write("beans at noon, still full at 2:30", date, "20:00")
            }
            func weekInToday(_ date: String, _ clock: String) async throws -> String? {
                try await ming.diary.days(in: ming.browser, at: Ming.now(date, clock))?.weekInToday
            }
            func keep(from monday: String?) async throws {
                try await ming.diary.keepQuestion(from: monday, in: ming.browser, at: Ming.now("2026-01-12", "08:00"))
            }
            #expect(try await ming.week("2026-01-12")?.isInToday == nil, "It goes on")
            #expect(try await ming.week("2025-12-31")?.isInToday == nil, "What it asked about is over")
            #expect(try await ming.week()?.isInToday == false)
            #expect(try await weekInToday("2026-01-12", "08:00") == nil)

            try await keep(from: "2026-01-05")
            #expect(try await ming.week()?.isInToday == true)
            #expect(try await weekInToday("2026-01-12", "00:00") == "2026-01-05")
            #expect(try await weekInToday("2026-01-18", "23:59") == "2026-01-05")
            #expect(try await weekInToday("2026-01-19", "00:00") == nil)
            #expect(try await ming.week("2026-01-05", now: ("2026-01-19", "00:00"))?.isInToday == nil)

            try await keep(from: nil)
            #expect(try await ming.week()?.isInToday == false)
            #expect(try await weekInToday("2026-01-12", "08:00") == nil)
        }
    }

    @Test
    func theQuestionOnThePage() async throws {
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entries = (0..<3).map { _ in UUID() }
            for (place, entry) in entries.enumerated() {
                let words = "bean soup with beans, still full at 11:59"
                let reply = try await ming.write(words, id: entry, start: place == 0 ? Start() : nil, in: client)
                if place == 0 { ming.session = reply.session }
            }
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            let week = try await moveToLastWeek(entries, config: config)
            struct Today: Decodable {
                struct Kept: Decodable, Equatable { var question, week: String }
                var kept: Kept?
            }
            struct Answer: Decodable { var notice: Components.Schemas.WeekNotice? }
            func inToday() async throws -> Today.Kept? {
                let reply = try await ming.ask(.get, "/api/days", in: client)
                let days = try JSONDecoder().decode([Today].self, from: Data(reply.text.utf8))
                #expect(days.count > 1 && days.dropFirst().allSatisfy { $0.kept == nil })
                return days[0].kept
            }
            func keep(_ isInToday: Bool, _ date: String) async throws -> HTTPResponse.Status {
                let change = "{\"inToday\": \(isInToday)}"
                let reply = try await ming.ask(.patch, "/api/weeks/\(date)", body: change, in: client)
                return reply.status
            }
            func notice() async throws -> Components.Schemas.WeekNotice? {
                let reply = try await ming.ask(.get, "/api/weeks/latest", in: client)
                let answer = try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8))
                return answer.notice
            }
            let question = "You stayed full after three meals with beans or lentils. Does it happen again?"
            #expect(try await notice()?.question == question)
            #expect(try await notice()?.inToday == false)
            #expect(try await inToday() == nil)

            // There is nothing to keep from this week, or from one without an entry.
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            #expect(try await keep(true, day(of: .now, in: toronto)) == .notFound)
            #expect(try await keep(true, "2020-01-01") == .notFound)
            #expect(try await inToday() == nil)
            #expect(try await keep(true, week[3]) == .noContent)
            #expect(try await notice()?.inToday == true)
            #expect(try await inToday() == .init(question: question, week: week[0]))
            #expect(try await keep(false, week[0]) == .noContent)
            #expect(try await inToday() == nil)
            #expect(try await keep(true, week[0]) == .noContent)

            // In a hard time nothing is asked.
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            #expect(try await inToday() == nil)
            #expect(try await keep(true, week[0]) == .notFound)
            try await run("UPDATE users SET badges_stopped_at = NULL", config: config)
            #expect(try await inToday()?.question == question)

            // Two meals are no pattern.
            #expect(try await ming.ask(.delete, "/api/entries/\(entries[1])", in: client).status == .noContent)
            #expect(try await inToday() == nil)
        }
    }

    // MARK: Someone else

    @Test
    func onlyTheirOwn() async throws {
        try await withMing { ming in
            try await ming.write("rice, slept badly", "2026-01-05", "12:00")
            let now = try Ming.now("2026-01-12", "08:00")
            #expect(try await ming.diary.week(with: nil, in: SessionToken(), at: now) == nil)

            // Lin wrote on the same day, and has no account yet.
            let code = InviteCode()
            try await ming.diary.postgres.save(Invite(name: "Lin"), under: code, logger: ming.diary.logger)
            let writing = Writing(words: "bread", invite: code, tickedIn: .gmt)
            let lin = Ming(
                diary: ming.diary,
                browser: try newBrowser(await ming.diary.save(writing, at: Ming.now("2026-01-06", "12:00"))))
            try await lin.write("beans", "2026-01-07", "12:00")
            #expect(try await lin.week() == nil)
            try await ming.diary.postgres.query(
                "UPDATE users SET google_id = '1002', expires_at = NULL WHERE google_id IS NULL",
                logger: ming.diary.logger)
            #expect(try await lin.week()?.days.flatMap(\.entries).map(\.words) == ["bread", "beans"])
            #expect(try await ming.week()?.days.flatMap(\.entries).map(\.words) == ["rice, slept badly"])
            #expect(try await lin.week()?.weeks == ["2026-01-05"])

            try await ming.diary.keepQuestion(from: "2026-01-05", in: lin.browser, at: now)
            #expect(try await lin.week()?.isInToday == true)
            #expect(try await ming.week()?.isInToday == false)

            _ = try await ming.diary.colour("water", in: lin.browser, from: .gmt, at: Ming.now("2026-01-07", "12:00"))
            #expect(try await lin.week()?.days[2].badges == ["water"])
            #expect(try await ming.week()?.days[2].badges == [])
        }
    }

    // MARK: The answer

    /// To three days of the week before, at noon. They were full until the evening.
    ///
    /// - Returns: all seven days of that week.
    private func moveToLastWeek(_ entries: [UUID], config: ConfigReader) async throws -> [String] {
        let toronto = try #require(TimeZone(identifier: "America/Toronto"))
        let week = try #require(daysOfWeek(with: day(of: .now.addingTimeInterval(-7 * 24 * 60 * 60), in: toronto)))
        for (place, entry) in entries.enumerated() {
            let date = week[place * 2]
            let noon = try #require(moment(on: date, at: 12 * 60, in: toronto))
            let evening = noon.addingTimeInterval(5 * 60 * 60)
            try await run(
                "UPDATE entries SET day = \(date)::date, written_at = \(noon) WHERE id = \(entry)", config: config)
            try await run(
                "UPDATE meals SET day = \(date)::date, eaten_at = \(noon) WHERE entry_id = \(entry)", config: config)
            try await run(
                "UPDATE feelings SET day = \(date)::date, felt_at = \(evening) WHERE entry_id = \(entry)",
                config: config)
        }
        return week
    }

    @Test
    func theAnswerForThePage() async throws {
        try await withSite(reader: Self.reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            #expect(try await ming.ask(.get, "/api/weeks/latest", in: client).status == .notFound)
            let entries = (0..<3).map { _ in UUID() }
            for (place, entry) in entries.enumerated() {
                let words = "bean soup with beans, bread and butter, still full at 11:59"
                let reply = try await ming.write(words, id: entry, start: place == 0 ? Start() : nil, in: client)
                if place == 0 { ming.session = reply.session }
            }
            #expect(try await ming.ask(.get, "/api/weeks/latest", in: client).status == .notFound, "No account")
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            // At 11:59 they were full yesterday. On a Monday, that is the week before.
            try await run(
                "UPDATE feelings SET day = entries.day FROM entries WHERE entries.id = entry_id", config: config)
            struct Answer: Decodable {
                struct Notice: Decodable { var question, from, about: String }
                struct Words: Decodable {
                    var words: String
                    var about: String?
                }
                struct Day: Decodable { var date: String }
                var days: [Day]
                var weeks: [String]
                var counts: [Words]?
                var tooFew: String?
                var notice: Notice?
                var headline: Components.Schemas.WeekHeadline?
                var stopped: Bool?
            }
            func ask(_ date: String) async throws -> Answer {
                let reply = try await ming.ask(.get, "/api/weeks/\(date)", in: client)
                return try JSONDecoder().decode(Answer.self, from: Data(reply.text.utf8))
            }
            let running = try await ask("latest")
            #expect(running.days.count == 7 && running.weeks == [] && running.counts == nil && running.stopped == nil)
            #expect(running.headline == nil)
            #expect(running.tooFew?.hasPrefix("One day on this page so far. ") == true)

            let week = try await moveToLastWeek(entries, config: config)
            try await run(
                """
                INSERT INTO user_badges (user_id, badge, kind, day, coloured_at)
                SELECT id, 'grain-foods', 'knowledge', \(week[0])::date, now() FROM users
                """, config: config)
            let answer = try await ask("latest")
            #expect(answer.days.map(\.date) == week && answer.weeks == [week[0]])
            let first = try #require(answer.counts?.first)
            #expect(first.words == "Beans and lentils" && first.about == "beans-and-lentils")
            #expect(answer.notice?.about == "beans-and-lentils")
            #expect(answer.headline?.question.hasSuffix("?") == true)
            #expect(answer.notice?.from == "From Monday’s bean soup, Wednesday’s bean soup and Friday’s bean soup.")
            let reply = try await ming.ask(.get, "/api/weeks/\(week[3])", in: client)
            #expect(reply.status == .ok && reply.cacheControl == "private, no-store")
            #expect(
                reply.text.contains(
                    """
                    {"badges":[{"id":"grain-foods","name":"Grain foods"}],"date":"\(week[0])","entries":\
                    [{"feelings":[{"after":"bean soup","time":"17:00","words":"still full at 11:59"}],"meals":\
                    [{"foods":[{"badge":"beans-and-lentils","group":"protein-foods","name":"Beans and lentils"},\
                    {"badge":"bread","group":"grain-foods","name":"Bread"}],"time":"12:00"}],"time":"12:00",\
                    "words":"bean soup with beans, bread and butter, still full at 11:59"}]}
                    """), "Butter has no picture and no food group")
            #expect(try await ming.ask(.get, "/api/weeks/2020-01-01", in: client).status == .notFound)

            // One serious entry, and the week only shows what they wrote.
            try await run("UPDATE entries SET safety = 'emergency' WHERE id = \(entries[0])", config: config)
            let serious = try await ask("latest")
            #expect(serious.counts == nil && serious.notice == nil && serious.headline == nil)
            try await run("UPDATE entries SET safety = 'none' WHERE id = \(entries[0])", config: config)
            #expect(try await ask("latest").headline == answer.headline)

            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            let stopped = try await ask("latest")
            #expect(stopped.stopped == true && stopped.counts == nil && stopped.notice == nil && stopped.headline == nil)
            #expect(stopped.days.map(\.date) == week)
        }
    }
}
