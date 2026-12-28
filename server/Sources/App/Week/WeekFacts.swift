/// What code works out from a week. The sentences say this, and nothing else.
///
/// It isn't saved. Whoever opens the week gets it from the entries that are there, so one that was undone is
/// out of it at once.
struct WeekFacts: Equatable, Sendable {
    /// Fewer days, or fewer meals, are no pattern.
    static let enough = 3

    /// On how many days something turned up.
    struct Count: Equatable, Sendable {
        /// A food badge, or the section about a food group.
        var id: String
        var days: Int
        /// Of a food, what it was in: the first meal of each day, in the order of the week. It leaves out what the
        /// book never quotes. Only Claude's text names them.
        var meals: [Pattern.Meal] = []
    }

    /// Something that happened after or at three meals or more.
    struct Pattern: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            /// They stayed full after meals with this food badge.
            case stayedFull(String)
            /// Every breakfast had one of these food badges: one or two.
            case breakfast([String])
        }
        struct Meal: Equatable, Sendable {
            /// Counted from Monday, which is 0.
            var day: Int
            var name: Week.Name
        }
        var kind: Kind
        /// All of them, in the order of the week.
        var meals: [Meal]
    }

    /// Before that, nothing is counted.
    var isOver: Bool
    var daysWritten: Int
    /// The one or two foods on the most days, when that is three or more.
    var foods: [Count] = []
    /// Those that came up, the most common first.
    var groups: [Count] = []
    var pattern: Pattern?

    /// Nil when something in it isn't for counting.
    init?(_ week: Week, questions: QuestionPicker) {
        let table = questions.table
        guard !week.areBadgesStopped, week.days.flatMap(\.entries).allSatisfy(\.canBeCounted) else { return nil }
        isOver = week.isOver
        daysWritten = week.days.count { !$0.entries.isEmpty }
        guard isOver, daysWritten >= Self.enough else { return }
        let quotable = eaten(in: week).filter(\.entry.canBeQuoted)
        foods = count(table.badgeOfAGroup, in: week).filter { $0.days >= Self.enough }.prefix(2).map { food in
            let meals = quotable.compactMap { $0.named(after: [food.id], table) }
            let first = each(meals.map(\.day)).compactMap { day in meals.first { $0.day == day } }
            return .init(id: food.id, days: food.days, meals: first)
        }
        groups = count(table.group(of:), in: week)
        pattern = stayedFull(in: week, table)
        // What toast and oats do all morning is the section Glycemic index. With diabetes, it keeps its own example.
        if pattern == nil, !questions.staysOnExample("glycemic-index", with: week.healthNotes) {
            pattern = sameBreakfast(in: week, table)
        }
    }
}

/// The most days first. Of two with as many, the one that came first in the week.
private func count(_ id: (Week.Food) -> String?, in week: Week) -> [WeekFacts.Count] {
    let days = week.days.map { Set($0.entries.flatMap(\.meals).flatMap(\.foods).compactMap(id)) }
    let all = week.days.flatMap(\.entries).flatMap(\.meals).flatMap(\.foods).compactMap(id)
    return each(all)
        .map { id in WeekFacts.Count(id: id, days: days.count { $0.contains(id) }) }
        .sorted { $0.days > $1.days }
}

/// "You stayed full after three meals with beans or lentils."
private func stayedFull(in week: Week, _ table: FoodTable) -> WeekFacts.Pattern? {
    let meals = eaten(in: week).filter { $0.meal.keptThemFull && $0.entry.canBeQuoted }
    // Coffee is in many of these meals too, but it isn't what kept them full.
    let foods = each(meals.flatMap(\.meal.foods).filter(table.canKeepFull).compactMap(table.badgeOfAGroup))
    let patterns = foods.map { food in
        WeekFacts.Pattern(kind: .stayedFull(food), meals: meals.compactMap { $0.named(after: [food], table) })
    }
    let most = patterns.max { $0.meals.count < $1.meals.count }
    return most.flatMap { $0.meals.count >= WeekFacts.enough ? $0 : nil }
}

/// "Every breakfast you wrote down had bread or oats."
private func sameBreakfast(in week: Week, _ table: FoodTable) -> WeekFacts.Pattern? {
    let meals = eaten(in: week).filter(\.meal.isBreakfast)
    let mornings = each(meals.map(\.day))
    guard mornings.count >= WeekFacts.enough, meals.allSatisfy(\.entry.canBeQuoted) else { return nil }
    let foods = each(meals.flatMap(\.meal.foods).compactMap(table.badgeOfAGroup))
    let pairs = foods.indices.flatMap { one in foods[(one + 1)...].map { [foods[one], $0] } }
    // One food in all of them says more than two.
    for foods in foods.map({ [$0] }) + pairs {
        let fitting = meals.compactMap { $0.named(after: foods, table) }
        let first = mornings.compactMap { morning in fitting.first { $0.day == morning } }
        if first.count == mornings.count { return .init(kind: .breakfast(foods), meals: first) }
    }
    return nil
}

/// A meal, with the entry it is in and its day, counted from Monday.
private struct Eaten {
    var day: Int
    var entry: Week.Entry
    var meal: Week.Meal

    /// Nil when it has none of these food badges.
    func named(after badges: [String], _ table: FoodTable) -> WeekFacts.Pattern.Meal? {
        guard let food = meal.foods.first(where: { table.badgeOfAGroup($0).map(badges.contains) == true })
        else { return nil }
        // Without a word of theirs, we still know what it was.
        let word = food.words.isEmpty ? table[food.id]?.plainName ?? "" : food.words
        return .init(day: day, name: .init(dish: meal.dish, food: word))
    }
}

private func eaten(in week: Week) -> [Eaten] {
    week.days.enumerated().flatMap { day, written in
        written.entries.flatMap { entry in entry.meals.map { Eaten(day: day, entry: entry, meal: $0) } }
    }
}

/// Each of them once, in the same order.
private func each<Value: Hashable>(_ values: [Value]) -> [Value] {
    var seen: Set<Value> = []
    return values.filter { seen.insert($0).inserted }
}

extension FoodTable {
    /// The section about its food group. A drink, a sauce and a cake have none.
    fileprivate func group(of food: Week.Food) -> String? { self[food.id]?.group.section }

    /// Its food badge, when it belongs to a food group.
    fileprivate func badgeOfAGroup(_ food: Week.Food) -> String? {
        group(of: food) == nil ? nil : self[food.id]?.badge
    }

    fileprivate func canKeepFull(_ food: Week.Food) -> Bool {
        let nutrients: [FoodFacts.Nutrient] = [.protein, .fat, .fibre]
        return nutrients.contains { self[food.id]?.amount(of: $0) == .aLot }
    }
}

extension FoodFacts.Group {
    /// The section about it, for the three groups of Canada's food guide.
    var section: String? {
        switch self {
        case .vegetables, .fruits: "vegetables-and-fruits"
        case .grains: "grain-foods"
        case .proteinFoods: "protein-foods"
        case .drinks, .oils, .noGroup, .packaged: nil
        }
    }
}
