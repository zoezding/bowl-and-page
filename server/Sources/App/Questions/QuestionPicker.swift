import EntryReader
import Foundation

/// A question that comes with a badge. The page only gets its text and its choices. Which one is right
/// stays on the server.
struct Question: Codable, Equatable, Sendable {
    /// Stays the same for good, so we can save which one someone left: `iron-own`, `iron-book`, `iron-1`.
    var id: String
    var text: String
    var choices: [Choice]

    struct Choice: Codable, Equatable, Sendable {
        var words: String
        /// Where the words begin in their entry, counted like in the browser. Nil for a button.
        var startsAt: Int?
        var isRight: Bool
        /// What it says after this choice: a hint, or what takes the place of the lesson when every
        /// choice is right.
        var says: String?
    }

    /// Nil when it has no such choice. When a food was written twice, both are right or both are wrong.
    func choice(_ words: String) -> Choice? {
        choices.first { $0.words == words }
    }

    /// Its choices are words of their entry, and not buttons.
    var isTapped: Bool { choices.contains { $0.startsAt != nil } }
}

/// Picks the question for a badge. When it can, it is about the words someone just wrote. Code fills in
/// the blanks, and adds nothing that isn't in `content/`.
struct QuestionPicker: Sendable {
    private let book: Book
    let table: FoodTable
    private let spare: [String: [Spare]]

    /// Fails if a file is missing or wrong, so a bad build stops when the server starts.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL, book: Book) throws {
        self.book = book
        table = try FoodTable(folder: folder)
        let file = try readContent("questions.json", in: folder, as: SpareQuestions.self)
        spare = Dictionary(grouping: file.spare, by: \.section)
    }

    /// The question about their own words, for an entry that brought this badge. Nil when only the one
    /// from the book will do.
    ///
    /// - Parameter food: the one that brought it.
    /// - Parameter words: the entry as they wrote it.
    func own(for badge: String, broughtBy food: String?, in entry: CheckedReading, _ words: String) -> Question? {
        guard let own = book.section(badge)?.lesson.question.own else { return nil }
        if let copied = CopiedLabel(words: words).question(own, for: badge) { return copied }
        return isAboutClaim(badge)
            ? aboutClaim(own, in: entry)
            : aboutMeal(own, for: badge, broughtBy: food, in: entry)
    }

    /// Whether something they heard brings it.
    func isAboutClaim(_ badge: String) -> Bool {
        ["link-or-cause", "big-or-small-risk", "kinds-of-studies", "who-was-studied"].contains(badge)
    }

    /// Whether a meal brings it. How hungry someone gets comes from their whole day, and Needs change from
    /// training.
    func isAboutMeal(_ badge: String) -> Bool {
        !isAboutClaim(badge) && !["hunger-has-many-causes", "needs-change"].contains(badge)
    }

    /// Whether someone who ever mentioned one of these is only asked about the example.
    func staysOnExample(_ badge: String, with healthNotes: Set<EntryReading.HealthNote>) -> Bool {
        let notes = book.section(badge)?.lesson.exampleOnlyFor ?? []
        return healthNotes.contains { notes.contains($0.rawValue) }
    }

    /// The question for someone who comes back to a badge that is still in pencil.
    ///
    /// - Parameter left: the ids of the questions they left without the right answer, the latest last.
    func next(for badge: String, after left: [String]) -> Question? {
        // When they have seen all of them, the one they saw longest ago.
        all(for: badge).min { one, other in
            (left.lastIndex(of: one.id) ?? -1) < (left.lastIndex(of: other.id) ?? -1)
        }
    }

    /// Those that are for everyone, the one of the book last.
    func all(for badge: String) -> [Question] {
        (spare[badge] ?? []).map(\.question) + [fromBook(for: badge)].compactMap { $0 }
    }

    /// Any question of a badge.
    ///
    /// - Parameter own: the one about their own words, if their entry has one.
    func question(_ id: String, for badge: String, own: Question? = nil) -> Question? {
        if id == own?.id { return own }
        if id == "\(badge)-book" { return fromBook(for: badge) }
        return spare[badge]?.first { $0.id == id }?.question
    }

    func fromBook(for badge: String) -> Question? {
        guard let section = book.section(badge) else { return nil }
        let question = section.lesson.question.example
        return Question(
            id: "\(badge)-book",
            text: question.text,
            choices: section.choices.map {
                .init(words: $0, isRight: $0 == question.answer, says: $0 == question.answer ? nil : question.hint)
            }
        )
    }

    // MARK: Their own words

    private func aboutMeal(
        _ own: Lesson.Question, for badge: String, broughtBy food: String?, in entry: CheckedReading
    ) -> Question? {
        let rules = MealQuestion(table: table, badge: badge)
        for meal in meals(of: entry, for: badge, broughtBy: food) {
            guard let (right, wrong) = rules.choices(in: meal) else { continue }
            var choices: [Question.Choice] = []
            for food in right {
                choices.append(.init(words: food.words, startsAt: food.startsAt, isRight: true))
            }
            for food in wrong {
                let hint = hint(own.hint, after: food)
                choices.append(.init(words: food.words, startsAt: food.startsAt, isRight: false, says: hint))
            }
            choices.sort { ($0.startsAt ?? 0) < ($1.startsAt ?? 0) }
            return Question(
                id: "\(badge)-own",
                text: own.text.replacing("{meal}", with: name(of: meal)),
                choices: choices
            )
        }
        return nil
    }

    /// The meals it could be about, the likeliest first.
    private func meals(
        of entry: CheckedReading, for badge: String, broughtBy food: String?
    ) -> [CheckedReading.Meal] {
        if badge == "what-keeps-you-full" {
            return entry.feelings.compactMap { feeling in
                guard feeling.kind == .full, case .inThisEntry(let meal)? = feeling.meal else { return nil }
                return entry.meals[meal]
            }
        }
        guard let food else { return entry.meals }
        let brought = entry.meals.filter { $0.foods.contains { $0.food == food } }
        return brought + entry.meals.filter { !$0.foods.contains { $0.food == food } }
    }

    /// "your beef noodle soup", or "this meal" when they didn't call it anything.
    private func name(of meal: CheckedReading.Meal) -> String {
        inSentence(meal.dish).map { "your " + $0 } ?? "this meal"
    }

    /// "beef noodle soup", as it stands in the middle of a sentence. Nil without a name.
    func inSentence(_ name: String) -> String? {
        var words = name.split(separator: " ").map(String.init)
        if words.count > 1, ["a", "an", "the", "some", "my", "our"].contains(words[0].lowercased()) {
            words.removeFirst()
        }
        guard let first = words.first else { return nil }
        // "Beef" and "Grilled" got their capital from the start of a sentence, but "Caesar" didn't.
        if table.isPlain(first) || first.hasSuffix("ed") { words[0] = first.lowercased() }
        return words.joined(separator: " ")
    }

    /// Fills in the word they tapped: "Walnuts are mostly fat", but "Olive oil is mostly fat".
    private func hint(_ hint: String?, after food: CheckedReading.Food) -> String? {
        guard let hint, let facts = food.food.flatMap({ table[$0] }) else { return hint }
        let choice: String = food.words.prefix(1).uppercased() + food.words.dropFirst()
        let isMany = isMany(food.words)
        var sentences = hint.components(separatedBy: ". ")
        for (place, sentence) in sentences.enumerated() where sentence.contains("{choice}") {
            let words = sentence.split(separator: " ").map { agreeing(String($0), withMany: isMany) }
            sentences[place] = words.joined(separator: " ")
                .replacing("{choice}", with: choice)
                .replacing("{brings}", with: facts.leavesSooner ?? "")
        }
        return sentences.joined(separator: ". ")
    }

    private func isMany(_ words: String) -> Bool {
        let words = words.lowercased()
        // Asparagus, hummus and molasses are one.
        return words.hasSuffix("s") && !["ss", "us", "asses"].contains { words.hasSuffix($0) }
    }

    private func agreeing(_ verb: String, withMany: Bool) -> String {
        let pairs = [
            ("is", "are"), ("has", "have"), ("doesn’t", "don’t"), ("tends", "tend"), ("holds", "hold"),
        ]
        guard let (one, many) = pairs.first(where: { $0.0 == verb || $0.1 == verb }) else { return verb }
        return withMany ? many : one
    }

    /// Every choice is right here, because each of them could explain the claim.
    private func aboutClaim(_ own: Lesson.Question, in entry: CheckedReading) -> Question? {
        // We never quote one about losing weight.
        for claim in entry.claims where !claim.aboutDieting {
            guard let facts = claim.food.flatMap({ table[$0] }) else { continue }
            let food = facts.name(in: claim.words)
            return Question(
                id: "link-or-cause-own",
                text: own.text.replacing("{food}", with: food),
                choices: (own.choices ?? []).map {
                    .init(words: $0, isRight: true, says: own.says?.replacing("{food}", with: food))
                }
            )
        }
        return nil
    }
}

extension FoodFacts {
    /// What they called it, such as "green tea" for tea. Otherwise its own name.
    fileprivate func name(in claim: String) -> String {
        let written = (also ?? []).filter { claim.range(of: $0, options: .caseInsensitive) != nil }
        let name = written.max { $0.count < $1.count } ?? plainName
        return Self.many[name] ?? name
    }

    /// "People who often have apples", and not "apple".
    private static let many = [
        "apple": "apples", "avocado": "avocados", "banana": "bananas", "egg": "eggs", "lemon": "lemons",
        "orange": "oranges", "peach": "peaches", "pear": "pears", "potato": "potatoes",
        "sweet potato": "sweet potatoes", "tomato": "tomatoes",
    ]
}

private struct SpareQuestions: Decodable {
    var spare: [Spare]
}

private struct Spare: Decodable, Sendable {
    var id: String
    var section: String
    var text: String
    var answer: String
    var others: [String]
    var hint: String

    var question: Question {
        let words = ([answer] + others).sorted { $0.lowercased() < $1.lowercased() }
        return Question(
            id: id,
            text: text,
            choices: words.map { .init(words: $0, isRight: $0 == answer, says: $0 == answer ? nil : hint) }
        )
    }
}
