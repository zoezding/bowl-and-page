/// What the rules get to know about one entry.
public struct EntryFacts: Codable, Sendable {
    /// Ids from `content/foods.json`. A food we don't recognise is nil.
    public var foods: [String?]
    public var feelings: [String]
    public var hasClaim: Bool
    /// The badges this person already has.
    public var found: [String]

    public init(foods: [String?], feelings: [String], hasClaim: Bool, found: [String]) {
        self.foods = foods
        self.feelings = feelings
        self.hasClaim = hasClaim
        self.found = found
    }

    enum CodingKeys: String, CodingKey {
        case foods, feelings, found
        case hasClaim = "has_claim"
    }
}
