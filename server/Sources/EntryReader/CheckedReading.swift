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
    /// `earlierMeals` are theirs, from the days before. A feeling that stands alone can belong to one.
    public func checked(
        against entry: String,
        writtenAt: Date,
        in timeZone: TimeZone,
        mealtimes: Mealtimes = Mealtimes(),
        earlierMeals: [EarlierMeal] = []
    ) -> CheckedReading {
        // Then the site shows where to get help, and uses nothing else.
        guard safety != .emergency, safety != .restricting else { return CheckedReading() }

        // The order in which people tell it: a meal, how they felt after it, then the next meal.
        var times: [Time] = []
        var placeOfMeal: [Int] = []
        var placeOfFeeling: [Int: Int] = [:]
        for (meal, reading) in meals.enumerated() {
            placeOfMeal.append(times.count)
            times.append(reading.time)
            for (feeling, reading) in feelings.enumerated() where reading.meal == meal + 1 {
                placeOfFeeling[feeling] = times.count
                times.append(reading.time)
            }
        }
        let clock = EntryClock(writtenAt: writtenAt, timeZone: timeZone, mealtimes: mealtimes)
        let moments = clock.moments(of: times)

        var checked = CheckedReading(healthNotes: Set(healthNotes))
        var finder = WordFinder(entry)
        for (meal, reading) in meals.enumerated() {
            // Claude translates the name of a dish, and could make one up. People only read their own words.
            let isTheirName = entry.range(of: reading.dish, options: .caseInsensitive) != nil
            checked.meals.append(
                CheckedReading.Meal(
                    dish: isTheirName ? reading.dish : "",
                    dishIsPlural: isTheirName && reading.dishIsPlural,
                    eatenAt: moments[placeOfMeal[meal]],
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
        for (feeling, reading) in feelings.enumerated() {
            let feltAt: Date
            let meal: CheckedReading.MealItFollowed?
            if let place = placeOfFeeling[feeling] {
                let itsMeal = reading.meal - 1
                feltAt = reading.time.saysNothing ? checked.meals[itsMeal].eatenAt : moments[place]
                meal = .inThisEntry(itsMeal)
            } else {
                feltAt = clock.moments(of: [reading.time])[0]
                meal = reading.kind.comesFromFood ? latest(of: earlierMeals, before: feltAt) : nil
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

    private func latest(of meals: [EarlierMeal], before feltAt: Date) -> CheckedReading.MealItFollowed? {
        let fourHours: TimeInterval = 4 * 60 * 60
        return meals
            .filter { $0.eatenAt <= feltAt && feltAt.timeIntervalSince($0.eatenAt) <= fourHours }
            .max { $0.eatenAt < $1.eatenAt }
            .map { .earlier($0) }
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
