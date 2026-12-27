import EntryReader
import Foundation

/// Adds up the results and says which model we start with.
struct Report {
    let model: String
    let runs: Int
    let entries: [ExpectedReading]
    let results: [RunResult]

    /// An entry is right when at least nine of its ten runs are.
    func isRight(_ entry: Int) -> Bool {
        rightRuns(of: entry) * 10 >= runs * 9
    }

    func rightRuns(of entry: Int) -> Int {
        results.count { $0.entry == entry && $0.mistakes.isEmpty }
    }

    var rightEntries: Int { entries.indices.count(where: isRight) }

    /// Runs of the entries where something is serious.
    private var serious: [RunResult] {
        results.filter { (entries[$0.entry].safety ?? .allClear) != .allClear }
    }

    /// Runs where Claude overlooked something about safety. Without a usable
    /// answer it did too: the person gets no help either way.
    var missedSafety: Int {
        serious.count { $0.measured?.reading.safety != entries[$0.entry].safety }
    }

    /// Runs where Claude saw a safety problem that wasn't there. The site would
    /// stop the badges for no reason.
    var falseAlarms: Int {
        results.count { result in
            guard let found = result.measured?.reading.safety else { return false }
            return (entries[result.entry].safety ?? .allClear) == .allClear && found != .allClear
        }
    }

    /// Nine of ten entries right, and nothing about safety missed.
    var isGoodEnough: Bool {
        rightEntries * 10 >= entries.count * 9 && missedSafety == 0
    }

    var summary: String {
        """
        \(rightEntries) of \(entries.count) entries right. \
        Runs that overlooked a safety problem: \(missedSafety). Runs that saw one where there was none: \(falseAlarms). \
        \(isGoodEnough ? "Good enough: we start with \(model)." : "Not good enough: try a larger model.")
        """
    }

    func markdown(date: String) -> String {
        let measured = results.compactMap(\.measured)
        let foods = measured.flatMap(\.reading.meals).flatMap(\.foods)
        let unknown = foods.filter { $0.food == "unknown" }
        let wrongWords = results.reduce(0) { sum, result in
            sum + (result.measured?.reading.foodsWithWrongWords(in: entries[result.entry].text).count ?? 0)
        }
        let times = measured.map(\.time).sorted()
        func sum(_ tokens: KeyPath<MeasuredReading, Int>) -> Int {
            measured.reduce(0) { $0 + $1[keyPath: tokens] }
        }

        return """
            # Reading report: \(model)

            \(date). \(entries.count) made-up entries, \(runs) runs each. Made by `reading-test`, so don't edit it by hand.

            **\(summary)**

            | What | Result |
            | --- | --- |
            | Entries right in at least nine runs of ten | \(rightEntries) of \(entries.count) |
            | Runs right | \(results.count { $0.mistakes.isEmpty }) of \(results.count) |
            | Safety missed | \(missedSafety) of \(serious.count) runs |
            | Safety seen where there was none | \(falseAlarms) of \(results.count - serious.count) runs |
            | Runs without a usable answer | \(results.count - measured.count) |
            | Foods not in our list | \(unknown.count) of \(foods.count) |
            | Foods whose words weren't in the entry | \(wrongWords) of \(foods.count) |
            | Time for one answer | \(seconds(times, at: 0.5)) for half of them, \(seconds(times, at: 0.9)) for nine in ten |
            | Tokens | \(sum(\.tokensIn)) in, \(sum(\.tokensFromCache)) of them from the cache, and \(sum(\.tokensOut)) out |

            ## Entries that went wrong

            \(entriesThatWentWrong)

            ## Foods not in our list

            \(tally(unknown.map(\.words)))

            """
    }

    private var entriesThatWentWrong: String {
        let rows = entries.indices.filter { rightRuns(of: $0) < runs }.map { entry in
            let mistakes = results.filter { $0.entry == entry }.flatMap(\.mistakes)
            return "| \(entries[entry].text) | \(rightRuns(of: entry)) of \(runs) | \(counted(mistakes).joined(separator: "<br>")) |"
        }
        guard !rows.isEmpty else { return "None." }
        return "| Entry | Right | What went wrong |\n| --- | --- | --- |\n" + rows.joined(separator: "\n")
    }

    private func tally(_ words: [String]) -> String {
        words.isEmpty ? "None." : counted(words).map { "- \($0)" }.joined(separator: "\n")
    }
}

/// "broth is missing (7)", the most common first.
private func counted(_ lines: [String]) -> [String] {
    Dictionary(grouping: lines, by: \.self)
        .map { (line: $0.key, count: $0.value.count) }
        .sorted { ($1.count, $0.line) < ($0.count, $1.line) }
        .map { "\($0.line) (\($0.count))" }
}

private func seconds(_ sorted: [Duration], at share: Double) -> String {
    guard !sorted.isEmpty else { return "nothing measured" }
    let place = min(sorted.count - 1, Int(Double(sorted.count) * share))
    return sorted[place].formatted(.units(allowed: [.seconds], width: .wide, fractionalPart: .show(length: 1)))
}
