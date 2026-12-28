import API
import Foundation

/// Puts the facts of a week into fixed sentences, as in `product/week.md`.
struct WeekSentences {
    typealias Words = Components.Schemas.WeekWords

    /// What every food badge and every section about a food group is called, such as "Eggs".
    let names: [String: String]
    private var questions: QuestionPicker

    init(book: Book, questions: QuestionPicker) {
        self.questions = questions
        var names = Dictionary(uniqueKeysWithValues: book.foods.map { ($0.id, $0.name) })
        for section in FoodFacts.Group.allCases.compactMap(\.section) { names[section] = book.section(section)?.name }
        self.names = names
    }

    /// "Eggs turned up on four days and bread on three. Protein foods were there on six, grain foods on five."
    /// Nil when nothing we know turned up.
    func counts(_ facts: WeekFacts) -> [Words]? {
        var pieces: [Words] = []
        func say(_ words: String) { pieces.append(.init(words: words)) }
        func name(_ count: WeekFacts.Count, isFirst: Bool) {
            let name = names[count.id] ?? count.id
            pieces.append(.init(words: isFirst ? name : name.lowercased(), about: count.id))
        }

        if let first = facts.foods.first {
            name(first, isFirst: true)
            say(" turned up on \(days(first.days))")
            if let second = facts.foods.dropFirst().first {
                let isAsOften = second.days == first.days
                say(isAsOften ? ", and so did " : " and ")
                name(second, isFirst: false)
                if !isAsOften { say(" on \(number(second.days))") }
            }
            say(facts.groups.isEmpty ? "." : ". ")
        }
        for (place, group) in facts.groups.enumerated() {
            let isFirst = place == 0
            name(group, isFirst: isFirst)
            // The first sentence said "days" already.
            let count = isFirst && facts.foods.isEmpty ? days(group.days) : number(group.days)
            say((isFirst ? " were there on " : " on ") + count + (group == facts.groups.last ? "." : ", "))
        }
        return pieces.isEmpty ? nil : pieces
    }

    /// Nil when they wrote on enough days.
    func tooFew(_ facts: WeekFacts) -> String? {
        guard facts.daysWritten < WeekFacts.enough else { return nil }
        guard facts.daysWritten > 0 else { return "Nothing on this page yet. Meals land here as you write them." }
        let days = facts.daysWritten == 1 ? "One day" : "Two days"
        let soFar = facts.isOver ? "" : " so far"
        return "\(days) on this page\(soFar). That’s not enough to look for a pattern, so here is what you wrote."
    }

    func notice(_ facts: WeekFacts) -> Components.Schemas.WeekNotice? {
        guard let pattern = facts.pattern else { return nil }
        let meals = quotes(pattern.meals)
        let from = "From \(list(meals, "and"))."
        switch pattern.kind {
        case .stayedFull(let food):
            let count = number(meals.count)
            return .init(
                question: "You stayed full after \(count) meals with \(either([food])). Does it happen again?",
                from: from, about: food)
        case .breakfast(let foods):
            return .init(
                question: "Every breakfast you wrote down had \(either(foods)). How do you feel by mid-morning?",
                from: from, about: "mornings")
        }
    }

    /// "Monday’s lentil soup"
    func quotes(_ meals: [WeekFacts.Pattern.Meal]) -> [String] {
        let weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return meals.compactMap { meal in name(of: meal.name).map { "\(weekdays[meal.day])’s \($0)" } }
    }

    /// "lentil soup". When they only listed foods, it's one of them.
    func name(of meal: Week.Name) -> String? {
        questions.inSentence(meal.dish) ?? questions.inSentence(meal.food)
    }

    /// "bread or oats", and "beans or lentils" for the badge Beans and lentils.
    private func either(_ foods: [String]) -> String {
        list(foods.flatMap { (names[$0] ?? $0).lowercased().components(separatedBy: " and ") }, "or")
    }

    func days(_ count: Int) -> String {
        count == 1 ? "one day" : "\(number(count)) days"
    }

    static let numbers = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

    private func number(_ count: Int) -> String {
        Self.numbers.indices.contains(count - 1) ? Self.numbers[count - 1] : "\(count)"
    }

    /// "rice, eggs and spinach"
    private func list(_ words: [String], _ last: String) -> String {
        guard words.count > 1, let end = words.last else { return words.joined() }
        return words.dropLast().joined(separator: ", ") + " \(last) " + end
    }
}
