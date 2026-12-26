/// Picks the knowledge badge that the foods of one entry bring.
///
/// This is the food part of `trial_badge`, the rule that `policy/badges.rego`
/// will hold. Once that rule is on `main`, it takes over and this file goes.
/// Until then both are tested with `policy/testdata/trial.json`.
enum TrialBadge {
    private static let drinks: Set<String> = [
        "almond-milk", "black-coffee", "bubble-tea", "chocolate-milk", "coffee", "juice", "latte",
        "matcha", "milk", "oat-milk", "pop", "smoothie", "soy-milk", "sports-drink", "tea", "water",
    ]

    /// The first that fits wins, so the order matters.
    static let order: [(badge: String, foods: Set<String>)] = [
        ("iron", ["beef", "beans", "chickpeas", "edamame", "hummus", "lentils", "tempeh", "tofu"]),
        ("water", drinks.union(["broth", "canned-soup", "cucumber", "orange"])),
        (
            "fats",
            [
                "avocado", "butter", "coconut-oil", "margarine", "nuts", "olive-oil",
                "peanut-butter", "salmon", "sesame-oil", "vegetable-oil",
            ]
        ),
        ("bones", ["cheese", "cottage-cheese", "flavoured-yogurt", "milk", "yogurt"]),
        ("colours", ["carrots", "kale", "spinach", "squash", "sweet-potato"]),
    ]

    /// Any meal can bring this one, when nothing in `order` does.
    static let anyMeal = "the-route"

    /// Every badge it can pick.
    static let all = Set(order.map { $0.badge } + [anyMeal])

    /// - Returns: the badge, and the food that brought it. The food is nil when
    ///   the whole meal did. Nothing at all when no new badge fits.
    static func pick(foods: [String], found: [String]) -> (badge: String, food: String?)? {
        for row in order where !found.contains(row.badge) {
            if let food = foods.first(where: row.foods.contains) {
                return (row.badge, food)
            }
        }
        // Alcohol is written down like anything else, but it never brings a badge.
        let isMeal = foods.contains { $0 != "beer-or-wine" }
        guard isMeal, !found.contains(anyMeal) else { return nil }
        return (anyMeal, nil)
    }
}
