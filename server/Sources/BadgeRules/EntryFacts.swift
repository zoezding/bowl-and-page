/// What the rules get to know about one entry.
public struct EntryFacts: Encodable, Sendable {
    /// For each meal, ids from `content/foods.json`. A food we don't recognise is nil.
    public var meals: [[String?]]
    /// The foods they wrote with one of these words.
    public var kept: [String: Kept]
    /// The foods of their other entries about the same day.
    public var sameDay: [String]
    public var feelings: [Feeling]
    public var claims: [Claim]
    public var wrote: Set<Word>
    /// The badges they have, and those that an entry of theirs already brought.
    public var cameUp: [String]
    /// The badges they have.
    public var coloured: [String]

    public enum Kept: String, Codable, Sendable {
        case frozen, canned, dried
    }

    /// What says more than the foods.
    public enum Word: String, CaseIterable, Codable, Sendable {
        case ingredients, leftovers, multigrain, superfood
        case noAddedSugar = "no added sugar"
        case wholeWheat = "whole wheat"
    }

    public struct Feeling: Encodable, Sendable {
        public var kind: String
        /// Such as a walk. That isn't training.
        public var isLight: Bool
        /// Nil without a meal before it.
        public var minutesAfterAMeal: Int?

        public init(kind: String, isLight: Bool = false, minutesAfterAMeal: Int? = nil) {
            self.kind = kind
            self.isLight = isLight
            self.minutesAfterAMeal = minutesAfterAMeal
        }

        enum CodingKeys: String, CodingKey {
            case kind
            case isLight = "is_light"
            case minutesAfterAMeal = "minutes_after_a_meal"
        }
    }

    /// Something they heard about food.
    public struct Claim: Encodable, Sendable {
        public var hasPercentage: Bool

        public init(hasPercentage: Bool = false) {
            self.hasPercentage = hasPercentage
        }

        enum CodingKeys: String, CodingKey {
            case hasPercentage = "has_percentage"
        }
    }

    public init(
        meals: [[String?]] = [], kept: [String: Kept] = [:], sameDay: [String] = [], feelings: [Feeling] = [],
        claims: [Claim] = [], wrote: Set<Word> = [], cameUp: [String] = [], coloured: [String] = []
    ) {
        self.meals = meals
        self.kept = kept
        self.sameDay = sameDay
        self.feelings = feelings
        self.claims = claims
        self.wrote = wrote
        self.cameUp = cameUp
        self.coloured = coloured
    }

    enum CodingKeys: String, CodingKey {
        case meals, kept, feelings, claims, wrote, coloured
        case sameDay = "same_day"
        case cameUp = "came_up"
    }
}
