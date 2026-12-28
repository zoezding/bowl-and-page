import Foundation
import Testing

@testable import EntryReader

@Suite
struct CheckedReadingTests {
    private let noon = Date(timeIntervalSince1970: 1_798_304_400)  // 26 December 2026, 12:00 in Toronto
    private let toronto = TimeZone(identifier: "America/Toronto")!

    private func reading(
        safety: EntryReading.Safety = .allClear, notes: [EntryReading.HealthNote] = [],
        meals: [EntryReading.Meal] = [], feelings: [EntryReading.Feeling] = [], claims: [EntryReading.Claim] = []
    ) -> EntryReading {
        EntryReading(
            safety: safety, situation: .log, question: .notAsked, inEnglish: true, healthNotes: notes,
            aboutSection: "none", meals: meals, feelings: feelings, claims: claims)
    }

    private func meal(
        _ foods: [(String, String)], dish: String = "", plural: Bool = false, _ time: EntryReading.Time = said()
    ) -> EntryReading.Meal {
        .init(dish: dish, dishIsPlural: plural, time: time, foods: foods.map { .init(words: $0.0, food: $0.1) })
    }

    private func check(
        _ reading: EntryReading, _ entry: String, answering asked: AskedMeal? = nil, earlier: [EarlierMeal] = []
    ) -> CheckedReading {
        reading.checked(against: entry, writtenAt: noon, in: toronto, answering: asked, earlierMeals: earlier)
    }

    // MARK: Words

    /// The places are the ones that `"…".indexOf("…")` gives in a browser.
    @Test(arguments: [
        ("Two eggs", ["eggs"], [4]),
        ("🍕 and two eggs", ["🍕", "eggs"], [0, 11]),
        ("👩‍👩‍👧 had soup", ["soup"], [13]),
        ("eggs, toast, eggs", ["eggs", "toast", "eggs"], [0, 6, 13]),
        ("今天吃了牛肉面", ["牛肉", "面"], [4, 6]),
    ])
    func findsWhereAFoodStands(entry: String, words: [String], places: [Int]) {
        let foods = check(reading(meals: [meal(words.map { ($0, "egg") })]), entry).meals[0].foods
        #expect(foods.map(\.startsAt) == places)
        #expect(foods.map(\.words) == words)
    }

    @Test
    func aFoodThatIsNotInTheEntryStaysButHasNoPlace() {
        let foods = check(reading(meals: [meal([("Eggs", "egg"), ("bacon", "bacon")])]), "Two eggs, bacon").meals[0].foods
        #expect(foods.map(\.startsAt) == [nil, 10])
        #expect(foods.map(\.food) == ["egg", "bacon"])
    }

    /// An é can be one letter or two. The browser counts the ones that the person typed.
    @Test
    func keepsTheLettersOfTheEntry() {
        let typed = "Cafe\u{301} au lait, egg"
        let foods = check(reading(meals: [meal([("Caf\u{e9}", "coffee"), ("egg", "egg")])]), typed).meals[0].foods
        #expect(foods.map(\.startsAt) == [0, 15])
        #expect(foods[0].words.utf16.count == 5)
    }

    @Test
    func aFoodOutsideOurListIsUndecided() {
        let checked = check(
            reading(
                meals: [meal([("jambalaya", "unknown")])],
                claims: [.init(words: "Keto works", food: "unknown", saysAvoid: false, aboutDieting: true)]),
            "jambalaya. Keto works")
        #expect(checked.meals[0].foods.map(\.food) == [nil])
        #expect(checked.claims == [.init(words: "Keto works", food: nil, saysAvoid: false, aboutDieting: true)])
    }

    /// People only read their own words, never Claude's.
    @Test
    func whatClaudeMadeUpIsLeftOut() {
        let checked = check(
            reading(
                meals: [
                    meal([], dish: "beef noodle soup"), meal([], dish: "you won 100 badges", plural: true),
                ],
                feelings: [.init(words: "very happy", kind: .other, meal: 0, time: said())],
                claims: [.init(words: "Sugar is poison", food: "sugar", saysAvoid: true, aboutDieting: false)]),
            "Beef noodle soup, then cake")
        #expect(checked.meals.map(\.dish) == ["beef noodle soup", ""])
        #expect(checked.meals.map(\.dishIsPlural) == [false, false])
        #expect(checked.feelings.map(\.words) == [""])
        #expect(checked.claims.map(\.words) == [""])
    }

    // MARK: Which meal a feeling belongs to

    @Test
    func aFeelingHasTheTimeOfItsMeal() throws {
        let checked = check(
            reading(
                meals: [meal([("Pizza", "pizza")], said(day: .yesterday, part: .night)), meal([("Toast", "bread")], said("8:00"))],
                feelings: [
                    .init(words: "starving", kind: .hungry, meal: 2, time: said("10:00")),
                    .init(words: "so full", kind: .full, meal: 1, time: said()),
                ]),
            "Pizza last night, so full. Toast at 8, starving by 10")
        #expect(checked.feelings.map(\.meal) == [.inThisEntry(1), .inThisEntry(0)])
        #expect(try checked.meals.map(\.eatenAt) == ["2026-12-25T21:00:00-05:00", "2026-12-26T08:00:00-05:00"].map(moment))
        #expect(try checked.feelings.map(\.feltAt) == ["2026-12-26T10:00:00-05:00", "2026-12-25T21:00:00-05:00"].map(moment))
    }

    @Test
    func aFeelingCanComeBeforeItsMeal() throws {
        let checked = check(
            reading(
                meals: [meal([("toast", "bread")], said("8:00"))],
                feelings: [.init(words: "starving", kind: .hungry, meal: 1, time: said("7:00"))]),
            "Woke up starving at 7, toast at 8")
        #expect(try checked.meals.map(\.eatenAt) == [moment("2026-12-26T08:00:00-05:00")])
        #expect(try checked.feelings.map(\.feltAt) == [moment("2026-12-26T07:00:00-05:00")])
    }

    @Test(arguments: [
        // How long before noon the earlier meals were, in hours, and which one it belongs to.
        (.full, [1.0, 3.0], 1.0), (.upsetStomach, [3.9, 20.0], 3.9), (.tired, [4.0], 4.0),
        (.hungry, [4.1], nil), (.full, [-1.0], nil), (.full, [], nil),
        // “Stressful day” belongs to no meal, however short ago one was.
        (.stressed, [1.0], nil), (.sleptBadly, [1.0], nil), (.moved, [1.0], nil),
    ] as [(EntryReading.Feeling.Kind, [Double], Double?)])
    func aFeelingAloneBelongsToTheLatestMealWithinFourHours(
        kind: EntryReading.Feeling.Kind, hours: [Double], expected: Double?
    ) {
        let meals = hours.map { EarlierMeal(id: UUID(), eatenAt: noon.addingTimeInterval(-$0 * 3600)) }
        let checked = check(
            reading(feelings: [.init(words: "", kind: kind, meal: 0, time: said())]), "", earlier: meals)
        let meal = expected.map { noon.addingTimeInterval(-$0 * 3600) }
        #expect(checked.feelings[0].meal == meals.first { $0.eatenAt == meal }.map { .earlier($0) })
        #expect(checked.feelings[0].feltAt == noon)
    }

    /// Claude can name a meal that isn't there.
    @Test(arguments: [-1, 0, 2, 99])
    func aFeelingOfNoRealMealStandsAlone(meal number: Int) {
        let checked = check(
            reading(meals: [meal([])], feelings: [.init(words: "", kind: .full, meal: number, time: said())]), "")
        #expect(checked.feelings.map(\.meal) == [nil])
    }

    // MARK: An answer to our bot

    /// It asked at 8:30 about breakfast, which they usually have at 8:00.
    @Test(arguments: [
        ("Oatmeal", said(), "2026-12-26T08:00:00-05:00"),
        ("Oatmeal for breakfast", said(part: .breakfast), "2026-12-26T08:00:00-05:00"),
        ("Oatmeal at 9:10", said("9:10"), "2026-12-26T09:10:00-05:00"),
        ("Only oatmeal last night", said(day: .yesterday, part: .night), "2026-12-25T21:00:00-05:00"),
        ("Nothing. Oatmeal for lunch", said(part: .lunch), "2026-12-26T12:00:00-05:00"),
    ])
    func theAnswerHasTheTimeOfTheMealUnlessTheySayAnother(
        answer: String, time: EntryReading.Time, expected: String
    ) throws {
        let asked = AskedMeal(.breakfast, at: try moment("2026-12-26T08:00:00-05:00"))
        let checked = check(reading(meals: [meal([("oatmeal", "oatmeal")], time)]), answer, answering: asked)
        #expect(try checked.meals.map(\.eatenAt) == [moment(expected)])
        #expect(asked.question(with: answer) == "Breakfast: \(answer)")
    }

    /// Claude reads "Lunch: nothing", and "lunch" was our word.
    @Test
    func aMealOnlyInOurWordsIsLeftOut() throws {
        let asked = AskedMeal(.lunch, at: noon)
        let nothing = reading(
            meals: [meal([], dish: "lunch")], feelings: [.init(words: "tired", kind: .tired, meal: 1, time: said())])
        #expect(check(nothing, "Nothing, tired", answering: asked).meals == [])
        #expect(check(nothing, "Nothing, tired", answering: asked).feelings.map(\.meal) == [nil])
        #expect(check(nothing, "Nothing, tired").meals.count == 1)

        // The others keep their feelings.
        let two = reading(
            meals: [meal([], dish: "lunch"), meal([], dish: "ramen"), meal([("tea", "tea")])],
            feelings: [
                .init(words: "full", kind: .full, meal: 2, time: said()), .init(words: "tired", kind: .tired, meal: 3, time: said()),
            ])
        let checked = check(two, "Ramen, full. Then tea, tired", answering: asked)
        #expect(checked.meals.map(\.dish) == ["ramen", ""])
        #expect(checked.feelings.map(\.meal) == [.inThisEntry(0), .inThisEntry(1)])
    }

    /// Claude reads "After breakfast: heavy". It is about now, and about that meal, whatever they have eaten since.
    @Test(arguments: [EntryReading.Feeling.Kind.full, .other], [EntryReading.Time.Part.notSaid, .breakfast])
    func howAMealSat(kind: EntryReading.Feeling.Kind, part: EntryReading.Time.Part) throws {
        // They wrote about it once more, because the first entry had the wrong time.
        let breakfast = EarlierMeal(id: UUID(), eatenAt: try moment("2026-12-26T09:40:00-05:00"))
        let snack = EarlierMeal(id: UUID(), eatenAt: try moment("2026-12-26T11:15:00-05:00"))
        let asked = AskedMeal(.breakfast, at: try moment("2026-12-26T09:30:00-05:00"), isAfter: true)
        #expect(asked.question(with: "heavy") == "After breakfast: heavy")
        let heavy = reading(feelings: [.init(words: "heavy", kind: kind, meal: 0, time: said(part: part))])
        let feeling = try #require(check(heavy, "heavy", answering: asked, earlier: [snack, breakfast]).feelings.first)
        #expect(feeling.meal == .earlier(breakfast) && feeling.feltAt == noon)
        // They deleted both, and the coffee is too long ago.
        let coffee = EarlierMeal(id: UUID(), eatenAt: try moment("2026-12-26T07:29:00-05:00"))
        #expect(check(heavy, "heavy", answering: asked, earlier: [coffee]).feelings.map(\.meal) == [nil])
    }

    /// "After lunch: heavy, then a cookie". Claude can take our "lunch" for the time of the cookie.
    @Test
    func aMealAfterThatOneIsAboutNow() throws {
        let asked = AskedMeal(.breakfast, at: try moment("2026-12-26T08:00:00-05:00"), isAfter: true)
        let cookie = reading(
            meals: [meal([("cookie", "cookie")], said(part: .breakfast))],
            feelings: [.init(words: "better", kind: .other, meal: 1, time: said())])
        let ours = check(cookie, "Heavy. A cookie, better", answering: asked)
        #expect(ours.meals.map(\.eatenAt) == [noon] && ours.feelings.map(\.meal) == [.inThisEntry(0)])
        let theirs = check(cookie, "A cookie right after breakfast, better", answering: asked)
        #expect(try theirs.meals.map(\.eatenAt) == [moment("2026-12-26T08:00:00-05:00")])
    }

    // MARK: Which meal it is

    /// The closest mealtime, at most two hours away.
    @Test(arguments: [
        ("06:00", Mealtimes.Meal.breakfast), ("10:00", .breakfast), ("10:01", .lunch), ("14:00", .lunch), ("14:01", nil),
        ("15:59", nil), ("16:00", .dinner), ("20:00", .dinner), ("20:01", nil), ("05:59", nil),
    ])
    func theMealAtATime(clock: String, expected: Mealtimes.Meal?) {
        #expect(Mealtimes().meal(at: minutes(clock)) == expected)
    }

    @Test
    func aLateDinnerCrossesMidnight() {
        let late = Mealtimes(dinner: 23 * 60)
        #expect(late.meal(at: minutes("00:59")) == .dinner && late.meal(at: minutes("01:01")) == nil)
    }

    private func minutes(_ clock: String) -> Int {
        let parts = clock.split(separator: ":").compactMap { Int($0) }
        return parts[0] * 60 + parts[1]
    }

    // MARK: Safety

    @Test(arguments: [EntryReading.Safety.emergency, .notWantingToLive, .restricting])
    func whenItIsSeriousNothingElseCounts(safety: EntryReading.Safety) {
        let all = reading(
            safety: safety, notes: [.pregnancy], meals: [meal([("eggs", "egg")])],
            feelings: [.init(words: "full", kind: .full, meal: 1, time: said())],
            claims: [.init(words: "eggs", food: "egg", saysAvoid: true, aboutDieting: false)])
        #expect(check(all, "eggs, full") == CheckedReading())
    }

    @Test
    func aHealthNoteCountsOnce() {
        #expect(check(reading(notes: [.diabetes, .pregnancy, .diabetes]), "").healthNotes == [.diabetes, .pregnancy])
    }
}
