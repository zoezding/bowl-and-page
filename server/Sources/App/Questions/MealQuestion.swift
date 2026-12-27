import EntryReader
import Foundation

/// Decides which words of a meal are right and wrong answers to the question of a badge. The rules
/// are in `content/food-almanac/foods.md`, under "Asking about their own words".
struct MealQuestion {
    var table: FoodTable
    var badge: String

    /// What a food is to this question.
    private enum Fit {
        case right, wrong
        /// It can't be tapped, because it has a little of what the question asks for.
        case neither
        /// With this in the meal, nobody knows which food brought the most.
        case spoilsIt
    }

    /// Whether the question only makes sense with one right answer, such as "most of the iron".
    private var asksForOne: Bool {
        ["iron", "water", "fats", "bones"].contains(badge)
    }

    /// The words to tap, or nil when this meal can't be the question.
    func choices(in meal: CheckedReading.Meal) -> (right: [CheckedReading.Food], wrong: [CheckedReading.Food])? {
        var right: [CheckedReading.Food] = []
        var wrong: [CheckedReading.Food] = []
        var allRight: Set<String> = []
        for food in meal.foods {
            guard let facts = food.food.flatMap({ table[$0] }) else {
                // Still to be decided, so it could be anything.
                if asksForOne { return nil }
                continue
            }
            let words = Set(parts(of: food.words))
            let canBeTapped = food.startsAt != nil && words.isDisjoint(with: Self.wholeDishes)
            switch fit(of: facts, called: words) {
            case .right:
                allRight.insert(facts.id)
                if canBeTapped { right.append(food) }
            case .wrong:
                if canBeTapped { wrong.append(food) }
            case .neither:
                break
            case .spoilsIt:
                if asksForOne { return nil }
            }
        }
        guard !right.isEmpty, !wrong.isEmpty, !asksForOne || allRight.count == 1 else { return nil }
        return (right, wrong)
    }

    private func fit(of food: FoodFacts, called words: Set<String>) -> Fit {
        switch badge {
        case "iron":
            return food.amount(of: .addedBackIron) == .aLot ? .spoilsIt : fit(food.iron, of: food)

        case "water":
            // It asks for a food, and a drink would bring more.
            if food.group == .drinks { return .spoilsIt }
            let fit = fit(food.amount(of: .water), of: food)
            let isNutOrOil = food.fat != nil && food.amount(of: .fat) == .aLot
            return fit == .wrong && !isNutOrOil ? .neither : fit

        case "fats":
            if food.fat == .inside { return .right }
            if food.fat == .youCanSee { return .neither }
            switch fit(food.amount(of: .fat), of: food) {
            case .right: return .spoilsIt
            case .wrong: return words.isDisjoint(with: Self.cookedWithFat) ? .wrong : .neither
            case let fit: return fit
            }

        case "bones":
            if ["spinach", "tofu", "soy-milk"].contains(food.id) { return .spoilsIt }
            let calcium = food.amount(of: .calcium)
            let hasSome = calcium == .aLot || calcium == .aLittle
            return hasSome && !words.isDisjoint(with: Self.notFromMilk) ? .spoilsIt : fit(calcium, of: food)

        case "colours":
            if ["carrots", "bell-pepper", "orange"].contains(food.id) { return .neither }
            let fit = fit(food.amount(of: .vitaminA), of: food)
            return fit == .right && food.colour == nil ? .neither : fit

        case "the-route":
            if ["juice", "deli-meat", "chocolate-milk"].contains(food.id) { return .neither }
            // The one question where a little is right too.
            return food.amount(of: .fibre) == .aLittle ? .right : fit(food.amount(of: .fibre), of: food)

        case "what-keeps-you-full":
            let nutrients: [FoodFacts.Nutrient] = [.protein, .fat, .fibre]
            let amounts = nutrients.map { food.amount(of: $0) }
            if amounts.contains(.aLot) { return .right }
            return amounts.allSatisfy { $0 == .almostNone } && food.leavesSooner != nil ? .wrong : .neither

        default:
            return .spoilsIt
        }
    }

    private func fit(_ amount: FoodFacts.Amount, of food: FoodFacts) -> Fit {
        switch amount {
        case .aLot: .right
        case .aLittle: .neither
        case .almostNone: .wrong
        case .unknown: food.canHoldAnything ? .spoilsIt : .neither
        }
    }

    /// The other foods are in it.
    private static let wholeDishes: Set<String> = [
        "soup", "soups", "stew", "salad", "salads", "sandwich", "wrap", "burrito", "taco", "tacos", "curry", "bowl",
    ]
    private static let cookedWithFat: Set<String> = [
        "fried", "fries", "fry", "mashed", "roast", "roasted", "coleslaw", "slaw", "creamy", "buttered", "crispy",
        "tempura",
    ]
    private static let notFromMilk: Set<String> = [
        "oat", "soy", "almond", "coconut", "rice", "cashew", "vegan", "plant",
    ]
}

extension FoodFacts {
    /// What it is made of when it has almost no protein, fat or fibre.
    var leavesSooner: String? {
        switch (amount(of: .sugars), amount(of: .water)) {
        case (.aLot, .aLot): "mostly water and sugars"
        case (.aLot, _): "mostly sugars"
        case (_, .aLot): "mostly water"
        default: nil
        }
    }
}

/// "Stir-fried noodles" is `stir`, `fried` and `noodles`.
private func parts(of words: String) -> [String] {
    words.lowercased().split { !$0.isLetter }.map(String.init)
}
