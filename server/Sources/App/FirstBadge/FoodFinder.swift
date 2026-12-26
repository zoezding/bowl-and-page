import Foundation

/// Finds foods in a sentence by looking for their names.
///
/// It only knows words, not what they mean: "no milk" still finds milk.
/// In `002-log-a-meal`, Claude reads the sentence instead.
struct FoodFinder: Sendable {
    /// Where a food is in the sentence. Counted in UTF-16, the way a browser counts.
    struct Match: Equatable, Sendable {
        var food: String
        var start: Int
        var length: Int
    }

    /// From a name, such as ["bok", "choy"], to the food's id.
    private var names: [[String]: String] = [:]
    private var longestName = 0

    init(foods: [Food]) {
        for food in foods {
            for name in [food.name] + (food.also ?? []) {
                let words = Self.words(in: name).map(\.plain)
                // Two foods can share a name. The first in the file wins.
                if names[words] == nil {
                    names[words] = food.id
                }
                longestName = max(longestName, words.count)
            }
        }
    }

    /// The foods in the order they were written, each one once.
    func foods(in sentence: String) -> [Match] {
        let words = Self.words(in: sentence)
        var found: [Match] = []
        var next = 0
        while next < words.count {
            guard let (food, count) = longestFood(in: words[next...]) else {
                next += 1
                continue
            }
            if !found.contains(where: { $0.food == food }) {
                let first = words[next]
                let last = words[next + count - 1]
                found.append(Match(food: food, start: first.start, length: last.end - first.start))
            }
            next += count
        }
        return found
    }

    /// Tries the longest name first, so "peanut butter" isn't butter.
    private func longestFood(in words: ArraySlice<Word>) -> (food: String, count: Int)? {
        for count in stride(from: min(longestName, words.count), to: 0, by: -1) {
            if let food = names[words.prefix(count).map(\.plain)] {
                return (food, count)
            }
        }
        return nil
    }

    private struct Word {
        /// Lower case and singular, to compare with.
        var plain: String
        var start: Int
        var end: Int
    }

    private static func words(in text: String) -> [Word] {
        text.matches(of: /[\p{L}\p{N}]+/).map { match in
            Word(
                plain: singular(match.output.lowercased()),
                start: text.utf16.distance(from: text.startIndex, to: match.range.lowerBound),
                end: text.utf16.distance(from: text.startIndex, to: match.range.upperBound)
            )
        }
    }

    /// Makes "noodles" and "noodle" the same. The result isn't always a real word,
    /// which is fine: names and sentences both go through here.
    static func singular(_ word: String) -> String {
        // Without the "s" these mean something else: green curry, a date, a stir fry.
        if ["greens", "dates", "fries"].contains(word) { return word }

        for ending in ["oes", "ches", "shes", "sses", "xes"] where word.hasSuffix(ending) {
            return String(word.dropLast(2))
        }
        if word.hasSuffix("ss") { return word }
        let short = word.hasSuffix("s") ? String(word.dropLast()) : word
        // "berry" and "berries" meet at "berrie".
        return short.hasSuffix("y") ? String(short.dropLast()) + "ie" : short
    }
}
