import Foundation

/// What someone copied from a package: a list of ingredients, or a percentage. Code finds both, and only in English.
/// Claude could copy them too, but every change to its instructions means paying for the reading test again.
///
/// A question about it has to be right. So whatever isn't clear is left out, and the question of the book comes.
struct CopiedLabel {
    /// Their entry.
    var words: String

    private struct Ingredient {
        /// As they wrote it, such as "sugars (honey, cane sugar)".
        var words: String
        var name: String
        /// The names in its brackets.
        var inside: [String]
    }

    /// Nil when nothing in the entry fits the question of this badge.
    func question(_ own: Lesson.Question, for badge: String) -> Question? {
        switch badge {
        case "ingredient-order": order(own)
        case "sugars-other-names": sugars(own)
        case "daily-value": share(own)
        default: nil
        }
    }

    /// Whether they copied the ingredients of something. One alone can be anything.
    var hasIngredients: Bool { ingredients.compactMap { $0 }.count > 1 }

    // MARK: The three questions

    /// Which one there is the most of. Only the first three are there to choose from.
    private func order(_ own: Lesson.Question) -> Question? {
        let first = ingredients.prefix(3).compactMap { $0 }
        let list = first.map(\.words).joined(separator: ", ")
        let isInCapitals = list == list.uppercased()
        let names = first.map { isInCapitals ? $0.name.lowercased() : inSentence($0.name) }
        guard names.count == 3, Set(names).count == 3, list.count <= 160 else { return nil }
        let end = ingredients.count == 3 ? "." : "…"
        return question(
            "ingredient-order", own.text.replacing("{ingredients}.", with: withCapital(list) + end),
            answer: names[0], others: Array(names.dropFirst()), hint: own.hint)
    }

    /// How many names are in the brackets. Without brackets nobody knows, because a food with only one added sugar
    /// doesn't need them.
    private func sugars(_ own: Lesson.Question) -> Question? {
        let kinds = ["one kind of", "two kinds of", "three kinds of", "four kinds of", "five kinds of", "six kinds of"]
        let found = ingredients.compactMap { $0 }.first { ["sugar", "sugars"].contains($0.name.lowercased()) }
        guard let found, let first = own.answer, kinds.indices.contains(found.inside.count - 1) else { return nil }
        let answer = kinds[found.inside.count - 1]
        let others = ((own.others ?? []) + [first]).filter { $0 != answer }
        return question(
            "sugars-other-names", own.text.replacing("{ingredients}", with: withCapital(found.words)),
            answer: answer, others: Array(others.suffix(2)), hint: own.hint)
    }

    /// Whether a percentage is a little or a lot. What lies in between has no name, so nobody is asked about it.
    private func share(_ own: Lesson.Question) -> Question? {
        // Not fat, because "milk, fat 2%" is something else. And "28% less" compares it with another food.
        let pattern =
            /\b(sodium|potassium|calcium|iron|fibre|fiber|sugars|saturated fat)\s*:?\s*(?:[0-9.]+\s*m?c?g,?\s*)?([0-9]{1,3})\s?%(?!\s*(?:less|more|lower|higher|fewer|off|reduced))/
        guard let found = words.firstMatch(of: pattern.ignoresCase()), let percent = Int(found.output.2),
            let aLot = own.answer, let aLittle = own.others?.first, percent <= 5 || percent >= 15
        else { return nil }
        let answer = percent >= 15 ? aLot : aLittle
        let others = ((own.others ?? []) + [aLot]).filter { $0 != answer }
        let text = own.text
            .replacing("{nutrient}", with: withCapital(String(found.output.1).lowercased()))
            .replacing("{percent}", with: "\(percent)%")
        return question("daily-value", text, answer: answer, others: others, hint: own.hint)
    }

    private func question(
        _ badge: String, _ text: String, answer: String, others: [String], hint: String?
    ) -> Question {
        let choices = ([answer] + others).sorted { $0.lowercased() < $1.lowercased() }
        return Question(
            id: "\(badge)-own",
            text: text,
            choices: choices.map { .init(words: $0, isRight: $0 == answer, says: $0 == answer ? nil : hint) }
        )
    }

    // MARK: Reading the list

    /// "Ingredients: oats, honey, salt" has one, and so has "Granola bar: oats, sugars (honey), salt". Nil stands for
    /// something in it that we can't read.
    private var ingredients: [Ingredient?] {
        let start = /\bingredients\s*(?::|\bare\b)|:(?=[^.!?\n]*\bsugars?\s*\()/
        guard let found = words.firstMatch(of: start.ignoresCase()) else { return [] }
        let rest = words[found.range.upperBound...]
        // "Contains: wheat" comes after the list, and isn't a part of it.
        let end = rest.firstMatch(of: /[.!?\n]|\b(?:may\s+contain|contains)\b/.ignoresCase())
        return parts(of: rest[..<(end?.range.lowerBound ?? rest.endIndex)]).map(ingredient)
    }

    /// Between the commas that aren't in brackets.
    private func parts(of list: Substring) -> [String] {
        var parts = [""]
        var depth = 0
        for character in list {
            if "([".contains(character) { depth += 1 }
            if ")]".contains(character) { depth -= 1 }
            if depth == 0, ",;".contains(character) {
                parts.append("")
            } else {
                parts[parts.count - 1].append(character)
            }
        }
        return parts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private func ingredient(_ part: String) -> Ingredient? {
        let words = part.lowercased().hasPrefix("and ") ? String(part.dropFirst(4)) : part
        guard let found = words.wholeMatch(of: /([\w’'\- ]+?)\s*(?:[\(\[]([^\(\)\[\]%]*)[\)\]])?/),
            found.output.1.count <= 30, found.output.1.contains(where: { $0.isLetter })
        else { return nil }
        let inside = String(found.output.2 ?? "").replacing(" and ", with: ",").split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return Ingredient(words: words, name: String(found.output.1), inside: inside)
    }

    /// "Oats" got its capital from the start of the list, but "BHT" stays.
    private func inSentence(_ name: String) -> String {
        guard name.dropFirst().first?.isLowercase == true else { return name }
        return name.prefix(1).lowercased() + name.dropFirst()
    }

    private func withCapital(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }
}
