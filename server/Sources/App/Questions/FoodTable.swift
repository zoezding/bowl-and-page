import EntryReader
import Foundation

/// What each food brings, from `content/foods.json`. How to read it is in
/// `content/food-almanac/foods.md`.
struct FoodTable: Sendable {
    private let foods: [String: FoodFacts]
    /// Every word in the names that is written without a capital.
    private let plainWords: Set<String>

    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        let all = try readContent("foods.json", in: folder, as: [FoodFacts].self)
        foods = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        var plainWords: Set<String> = []
        for food in all {
            for name in [food.plainName] + (food.also ?? []) {
                for word in name.split(separator: " ") where word.lowercased() == word {
                    plainWords.insert(String(word))
                }
            }
        }
        self.plainWords = plainWords
    }

    subscript(id: String) -> FoodFacts? {
        foods[id]
    }

    /// Every food that counts for a food badge, and which one that is.
    var withBadge: [(food: String, badge: String)] {
        foods.values.compactMap { food in food.badge.map { (food.id, $0) } }
    }

    /// What stands up on the page for a sentence, as ids of food badges: each once, and at most four.
    func drawings(of foods: [String]) -> [String] {
        var drawings: [String] = []
        for badge in foods.compactMap({ self[$0]?.badge }) where !drawings.contains(badge) {
            drawings.append(badge)
        }
        return Array(drawings.prefix(4))
    }

    /// The food badges an entry could bring, the first food of the sentence first.
    ///
    /// A dish counts as its last word, so beef noodle soup is noodles, and only then beef. The page has the same
    /// rule in `web/src/home/sentence.ts`: the question on the table is about the food that comes first here.
    func badges(of foods: [CheckedReading.Food], in words: String) -> [String] {
        let words = Array(words.utf16)
        var badges: [String] = []
        /// Foods that stand right behind each other.
        var dish: [String] = []
        var end: Int?
        for food in foods {
            guard let badge = food.food.flatMap({ self[$0]?.badge }) else { continue }
            var between = ","
            if let end, let start = food.startsAt, end < start {
                between = String(decoding: words[end..<start], as: UTF16.self)
            }
            if between.wholeMatch(of: /[ -]+(?:fried )?/.ignoresCase()) == nil {
                badges += dish.reversed()
                dish = []
            }
            dish.append(badge)
            end = food.startsAt.map { $0 + food.words.utf16.count }
        }
        var seen: Set<String> = []
        return (badges + dish.reversed()).filter { seen.insert($0).inserted }
    }

    /// Whether a word only has a capital because it stands at the start, like "Beef" and unlike "Caesar".
    func isPlain(_ word: String) -> Bool {
        plainWords.contains(word.lowercased())
    }
}

struct FoodFacts: Decodable, Sendable {
    var id: String
    var name: String
    var also: [String]?
    var group: Group
    /// The food badge it counts for. Pizza has none, for example.
    var badge: String?
    var aLot: [Nutrient]?
    var some: [Nutrient]?
    /// The columns where we don't know about a nutrient that isn't listed.
    var unsure: [Column]?
    var fat: Fat?
    var colour: Colour?

    enum Group: String, CaseIterable, Decodable, Sendable {
        case grains, vegetables, fruits, drinks
        case proteinFoods = "protein foods"
        case oils = "oils, sauces and spreads"
        case noGroup = "no group"
        case packaged = "packaged foods and supplements"
    }

    enum Column: String, Decodable, Sendable {
        case nutrients
        case vitamins = "vitamins and minerals"
    }

    enum Fat: String, Decodable, Sendable {
        case inside
        case youCanSee = "you can see"
    }

    enum Colour: String, Decodable, Sendable {
        case darkGreen = "dark green"
        case orange
    }

    enum Nutrient: String, Decodable, Sendable {
        case starch, sugars, carbs, fibre, protein, fat, water
        case vitaminA = "vitamin A"
        case vitaminC = "vitamin C"
        case vitaminD = "vitamin D"
        case vitaminE = "vitamin E"
        case vitaminK = "vitamin K"
        case bVitamins = "B vitamins"
        case b12 = "B12"
        case folate, calcium, iodine, potassium, sodium, zinc, iron
        case hemeIron = "heme iron"
        case nonhemeIron = "nonheme iron"
        case addedBackIron = "added-back iron"
        case addedBackBVitamins = "added-back B vitamins"

        var column: Column {
            switch self {
            case .starch, .sugars, .carbs, .fibre, .protein, .fat, .water: .nutrients
            default: .vitamins
            }
        }
    }

    enum Amount: Sendable {
        case aLot, aLittle, almostNone, unknown
    }

    func amount(of nutrient: Nutrient) -> Amount {
        if aLot?.contains(nutrient) == true { return .aLot }
        if some?.contains(nutrient) == true { return .aLittle }
        return unsure?.contains(nutrient.column) == true ? .unknown : .almostNone
    }

    /// All kinds that count. Iron that was added back to flour doesn't, but it isn't nothing either.
    var iron: Amount {
        let kinds: [Nutrient] = [.hemeIron, .nonhemeIron, .iron]
        let amounts = kinds.map { amount(of: $0) }
        if amounts.contains(.aLot) { return .aLot }
        let isAddedBack = [.aLot, .aLittle].contains(amount(of: .addedBackIron))
        return amounts.contains(.aLittle) || isAddedBack ? .aLittle : amounts[0]
    }

    /// It is made in many ways, such as a smoothie or a frozen dinner.
    var canHoldAnything: Bool {
        let isPartlyKnown = ((aLot ?? []) + (some ?? [])).contains { $0.column == .nutrients }
        return group == .packaged || (unsure?.contains(.nutrients) == true && isPartlyKnown)
    }

    /// As it stands in the middle of a sentence.
    var plainName: String {
        ["Swiss chard", "Napa cabbage"].contains(name) ? name : name.lowercased()
    }
}
