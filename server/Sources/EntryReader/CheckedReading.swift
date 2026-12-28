import Foundation

/// What an entry means, once code has checked what Claude says about it. This is what we save.
public struct CheckedReading: Equatable, Sendable {
    public var healthNotes: Set<EntryReading.HealthNote> = []
    public var meals: [Meal] = []
    public var feelings: [Feeling] = []
    public var claims: [Claim] = []

    public struct Meal: Equatable, Sendable {
        /// Empty when they didn't call it anything.
        public var dish: String
        public var dishIsPlural: Bool
        public var eatenAt: Date
        public var foods: [Food]
    }

    public struct Food: Equatable, Sendable {
        /// An id from `content/foods.json`. Nil while it is undecided.
        public var food: String?
        public var words: String
        /// Where the words begin in the entry, counted in UTF-16 like in the browser. Nil when they
        /// aren't there, and then nobody can tap them.
        public var startsAt: Int?
    }

    public struct Feeling: Equatable, Sendable {
        /// Empty when they aren't in the entry.
        public var words: String
        public var kind: EntryReading.Feeling.Kind
        public var feltAt: Date
        public var meal: MealItFollowed?
    }

    public enum MealItFollowed: Equatable, Sendable {
        /// The place in `meals`, counting from 0.
        case inThisEntry(Int)
        case earlier(EarlierMeal)
    }

    public struct Claim: Equatable, Sendable {
        /// Empty when they aren't in the entry.
        public var words: String
        /// Nil when it is about no food of our list.
        public var food: String?
        public var saysAvoid: Bool
        public var aboutDieting: Bool
    }
}

/// A meal from an entry before this one.
public struct EarlierMeal: Equatable, Sendable {
    public var id: UUID
    public var eatenAt: Date

    public init(id: UUID, eatenAt: Date) {
        self.id = id
        self.eatenAt = eatenAt
    }
}

extension EntryReading {
    /// - Parameters:
    ///   - asked: the meal our bot asked about, when this is the answer.
    ///   - earlierMeals: theirs, from entries before this one. A feeling that stands alone can belong to one of them.
    public func checked(
        against entry: String,
        writtenAt: Date,
        in timeZone: TimeZone,
        mealtimes: Mealtimes = Mealtimes(),
        answering asked: AskedMeal? = nil,
        earlierMeals: [EarlierMeal] = []
    ) -> CheckedReading {
        // Then the site shows where to get help, and uses nothing else.
        guard ![.emergency, .notWantingToLive, .restricting].contains(safety) else { return CheckedReading() }
        let (meals, feelings) = asked.map { withoutOurWords($0, in: entry) } ?? (meals, feelings)

        let clock = EntryClock(writtenAt: writtenAt, timeZone: timeZone, mealtimes: mealtimes)
        let mealMoments = zip(
            meals,
            clock.moments(
                of: meals.enumerated().map { meal, reading in
                    (reading.time, feelings.filter { $0.meal == meal + 1 }.map(\.time))
                })
        ).map { meal, moment in
            if let asked, !asked.isAfter, asked.isWhen(meal.time) { asked.time } else { moment }
        }

        var checked = CheckedReading(healthNotes: Set(healthNotes))
        var finder = WordFinder(entry)
        for (reading, eatenAt) in zip(meals, mealMoments) {
            let isTheirName = reading.hasTheirName(in: entry)
            checked.meals.append(
                CheckedReading.Meal(
                    dish: isTheirName ? reading.dish : "",
                    dishIsPlural: isTheirName && reading.dishIsPlural,
                    eatenAt: eatenAt,
                    foods: reading.foods.map { food in
                        let found = finder.next(food.words)
                        return CheckedReading.Food(
                            food: food.food == "unknown" ? nil : food.food,
                            words: found.map { String(entry[$0]) } ?? food.words,
                            startsAt: found.map { entry.utf16.distance(from: entry.startIndex, to: $0.lowerBound) }
                        )
                    }
                ))
        }
        for reading in feelings {
            let feltAt: Date
            let meal: CheckedReading.MealItFollowed?
            if meals.indices.contains(reading.meal - 1) {
                feltAt = clock.moment(of: reading.time, near: mealMoments[reading.meal - 1])
                meal = .inThisEntry(reading.meal - 1)
            } else {
                feltAt = clock.moment(of: reading.time)
                meal =
                    if let asked, asked.isAfter {
                        closest(of: earlierMeals, to: asked.time)
                    } else {
                        reading.kind.comesFromFood ? latest(of: earlierMeals, before: feltAt) : nil
                    }
            }
            checked.feelings.append(
                CheckedReading.Feeling(
                    words: entry.contains(reading.words) ? reading.words : "",
                    kind: reading.kind, feltAt: feltAt, meal: meal
                ))
        }
        checked.claims = claims.map { claim in
            CheckedReading.Claim(
                words: entry.contains(claim.words) ? claim.words : "",
                food: claim.food == "unknown" ? nil : claim.food,
                saysAvoid: claim.saysAvoid, aboutDieting: claim.aboutDieting
            )
        }
        return checked
    }

    /// "Lunch: nothing" can look like a meal without foods, and "After lunch: tired" like a feeling at noon. But
    /// "lunch" was our word.
    private func withoutOurWords(_ asked: AskedMeal, in entry: String) -> ([Meal], [Feeling]) {
        let theirs = meals.indices.filter { !meals[$0].foods.isEmpty || meals[$0].hasTheirName(in: entry) }
        let isOurs = asked.isAfter && !entry.localizedCaseInsensitiveContains(asked.meal.rawValue)
        let meals = theirs.map { place in
            var meal = self.meals[place]
            if isOurs, asked.isNamed(in: meal.time) { meal.time.part = .notSaid }
            return meal
        }
        let feelings = feelings.map { feeling in
            var feeling = feeling
            // They count the meals from 1, and 0 is none.
            feeling.meal = (theirs.firstIndex(of: feeling.meal - 1) ?? -1) + 1
            // Even "lunch was heavy" says how they are now.
            if asked.isAfter, asked.isNamed(in: feeling.time) { feeling.time.part = .notSaid }
            return feeling
        }
        return (meals, feelings)
    }

    /// The meal the question was about. They may have corrected its time since.
    private func closest(of meals: [EarlierMeal], to time: Date) -> CheckedReading.MealItFollowed? {
        let twoHours: TimeInterval = 2 * 60 * 60
        func apart(_ meal: EarlierMeal) -> TimeInterval { abs(meal.eatenAt.timeIntervalSince(time)) }
        return meals.filter { apart($0) <= twoHours }.min { apart($0) < apart($1) }.map { .earlier($0) }
    }

    private func latest(of meals: [EarlierMeal], before feltAt: Date) -> CheckedReading.MealItFollowed? {
        let fourHours: TimeInterval = 4 * 60 * 60
        return meals
            .filter { $0.eatenAt <= feltAt && feltAt.timeIntervalSince($0.eatenAt) <= fourHours }
            .max { $0.eatenAt < $1.eatenAt }
            .map { .earlier($0) }
    }
}

extension EntryReading.Meal {
    /// Claude translates the name of a dish, and could make one up. People only read their own words.
    fileprivate func hasTheirName(in entry: String) -> Bool {
        !dish.isEmpty && entry.range(of: dish, options: .caseInsensitive) != nil
    }
}

extension EntryReading.Feeling.Kind {
    /// A stressful day, a bad night or a walk doesn't belong to the last meal just because it came after it.
    fileprivate var comesFromFood: Bool {
        switch self {
        case .hungry, .full, .tired, .upsetStomach: true
        case .sleptBadly, .stressed, .moved, .other: false
        }
    }
}

/// Finds words in an entry from left to right, so that a word someone wrote twice is found twice.
struct WordFinder {
    private var rest: Substring

    init(_ entry: String) {
        rest = entry[...]
    }

    /// Letter for letter. Nil when they aren't there.
    mutating func next(_ words: String) -> Range<String.Index>? {
        guard !words.isEmpty, let found = rest.range(of: words) else { return nil }
        rest = rest[found.upperBound...]
        return found
    }
}
