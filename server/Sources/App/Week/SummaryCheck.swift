import API
import EntryReader

/// Why a text of Claude about a week isn't shown. The names go into the log, so they say nothing about the week.
enum SummaryProblem: String, Error {
    /// Too long, or not a sentence.
    case wrongShape = "the shape"
    /// Not the number of that food, or a food without one.
    case wrongNumber = "a number"
    /// A meal or another word that isn't in the facts, nor one of `summaryWords`.
    case wrongWord = "a word"
    /// It leaves out a food or a food group.
    case incomplete = "something missing"
}

/// What Claude gets to know about a week, and what it may make of it.
extension WeekSentences {
    /// More than Claude is asked for, but it still fits on the page.
    static let longestSummary = 300

    /// The foods and food groups that `counts` names, with their days, and some of the meals a food was in.
    func list(_ facts: WeekFacts) -> String {
        func lines(_ title: String, _ counts: [WeekFacts.Count]) -> [String] {
            guard !counts.isEmpty else { return [] }
            return [title]
                + counts.map { count in
                    let meals = meals(of: count).joined(separator: "; ")
                    return "- \(name(of: count)): \(days(count.days))" + (meals.isEmpty ? "" : " (\(meals))")
                }
        }
        return (lines("Foods", facts.foods) + lines("Food groups", facts.groups)).joined(separator: "\n")
    }

    /// Reads Claude's text from its first word to its last, and compares each of them with the facts. What comes
    /// back are the same words in pieces, like `counts`.
    ///
    /// - Throws: `SummaryProblem` as soon as something doesn't fit.
    func pieces(of text: String, from facts: WeekFacts) throws -> [Words] {
        // "Nuts and seeds" would come before "Nuts".
        var missing = (facts.foods + facts.groups).sorted { name(of: $0).count > name(of: $1).count }
        guard !missing.isEmpty, text.count <= Self.longestSummary, text.last == ".", text.first?.isUppercase == true
        else { throw SummaryProblem.wrongShape }

        var pieces: [Words] = []
        var rest = withCurlyApostrophes(text)[...]
        func say(_ words: String) {
            if let last = pieces.indices.last, pieces[last].about == nil {
                pieces[last].words += words
            } else {
                pieces.append(.init(words: words))
            }
            rest = rest.dropFirst(words.count)
        }

        // The food named last. Its number comes next, and only its own meals can follow.
        var current: WeekFacts.Count?
        var isCounted = true
        while let next = rest.first {
            if let current, let meal = meals(of: current).first(where: { rest.begins(with: $0) }) {
                say(meal)
            } else if let place = missing.firstIndex(where: { rest.begins(with: name(of: $0)) }) {
                guard isCounted else { throw SummaryProblem.wrongNumber }
                let food = missing.remove(at: place)
                let words = String(rest.prefix(name(of: food).count))
                pieces.append(.init(words: words, about: food.id))
                rest = rest.dropFirst(words.count)
                current = food
                isCounted = false
            } else if next.isLetter {
                let word = String(rest.prefix(while: \.isLetter))
                if let number = Self.numbers.firstIndex(of: word.lowercased()) {
                    guard let current, !isCounted, current.days == number + 1 else { throw SummaryProblem.wrongNumber }
                    isCounted = true
                } else if !summaryWords.contains(word.lowercased()) {
                    throw SummaryProblem.wrongWord
                }
                say(word)
            } else if " ,:.".contains(next) {
                say(String(next))
            } else {
                throw next.isNumber ? SummaryProblem.wrongNumber : .wrongWord
            }
        }
        guard missing.isEmpty, isCounted else { throw SummaryProblem.incomplete }
        return pieces
    }

    private func name(of count: WeekFacts.Count) -> String { names[count.id] ?? count.id }

    /// "Monday’s lentil soup". One with a very long name doesn't fit into a short text.
    private func meals(of count: WeekFacts.Count) -> [String] {
        quotes(count.meals).map(withCurlyApostrophes).filter { $0.count <= 45 }
    }

    /// Claude may write either kind, and so may they.
    private func withCurlyApostrophes(_ text: String) -> String { text.replacing("'", with: "’") }
}

extension Substring {
    /// Whether these words come next, whatever their capitals, and aren't only the start of a longer word.
    fileprivate func begins(with words: String) -> Bool {
        prefix(words.count).lowercased() == words.lowercased() && dropFirst(words.count).first?.isLetter != true
    }
}
