import EntryReader
import Foundation
import Testing

@testable import BadgeRules

/// Run `policy/build.sh` first. These tests read the rules it compiles.
@Suite
struct BadgeRulesTests {
    @Test(arguments: try Cases.read().cases)
    func bringsTheSameBadgeAsRego(_ one: Cases.Case) async throws {
        let rules = try await BadgeRules(compiledRules: compiledRules)
        let brought = try await rules.badge(for: one.entry.facts)
        #expect(brought == one.badge.map { BroughtBadge(badge: $0, food: one.food) })
    }

    /// With everything above it in the list, so it's the turn of this row.
    @Test(arguments: try Cases.read().rows)
    func everyRowBringsItsBadge(_ row: Cases.Row) async throws {
        let rules = try await BadgeRules(compiledRules: compiledRules)
        let list = try Cases.read().list
        let badge = list[row.row - 1]
        var facts = row.entry.facts
        facts.cameUp = list.prefix(row.row - 1).filter { $0 != badge }
        let brought = try await rules.badge(for: facts)
        if let food = row.brings.first {
            #expect(brought == BroughtBadge(badge: badge, food: food))
        } else {
            #expect(brought?.badge != badge)
        }
    }

    /// The table in `product/badge-rules.md`.
    @Test
    func twentyOneBowlsOfBeefNoodleSoup() async throws {
        let rules = try await BadgeRules(compiledRules: compiledRules)
        let bowls = try Cases.read().bowls
        #expect(bowls.bring.count == 21)
        var bowl = EntryFacts(meals: [bowls.meal])
        for expected in bowls.bring {
            let brought = try await rules.badge(for: bowl)
            #expect(brought == BroughtBadge(badge: expected.badge, food: expected.food))
            bowl.cameUp.append(expected.badge)
        }
        // Then they come back from the top, except the ones that are coloured in.
        bowl.coloured = ["iron", "the-route"]
        #expect(try await rules.badge(for: bowl)?.badge == "water")
        bowl.coloured = bowls.bring.map(\.badge)
        #expect(try await rules.badge(for: bowl) == nil)
        // What fits stays the same: "20 more to learn from this bowl" after the first one.
        #expect(Set(try await rules.everyBadge(for: bowl).map(\.badge)) == Set(bowls.bring.map(\.badge)))
        #expect(try await rules.everyBadge(for: EntryFacts(meals: [])) == [])
    }

    /// The outline of a badge flies to its page, and the question stands there.
    @Test
    func everyBadgeOnTheListHasAPage() throws {
        let folder = repository.appending(path: "content/sections")
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
        let pages = (files?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "json" }
            .map { $0.deletingPathExtension().lastPathComponent }
        let list = try Cases.read().list
        #expect(list.count == 51)
        #expect(Set(list).subtracting(pages) == [])
        // This one only comes from its page.
        #expect(Set(pages).subtracting(list) == ["recommended-amounts"])
    }

    /// A name that is spelled wrong in the rules fits nothing, and nobody would notice.
    @Test
    func everyNameInTheRulesExists() throws {
        func words(in value: Any) -> [String] {
            switch value {
            case let word as String: [word]
            case let list as [Any]: list.flatMap(words)
            case let fields as [String: Any]: fields.keys + fields.values.flatMap(words)
            default: []
            }
        }
        let foods = try Data(contentsOf: repository.appending(path: "content/foods.json"))
        var known = Set(words(in: try JSONSerialization.jsonObject(with: foods)))
        known.formUnion(try Cases.read().list)
        known.formUnion(EntryReading.Feeling.Kind.allCases.map(\.rawValue))
        known.formUnion(EntryFacts.Word.allCases.map(\.rawValue))
        // Two groups that count as one, and the names of the rules' own fields.
        known.formUnion(["vegetables and fruits", "badge", "food", "one", "other", "lines"])

        let rules = try String(contentsOf: repository.appending(path: "policy/badges.rego"), encoding: .utf8)
        let code = rules.split(separator: "\n").filter { !$0.hasPrefix("#") }.joined(separator: "\n")
        let names = Set(code.matches(of: /"([^"]+)"/).map { String($0.output.1) })
        #expect(names.count > 90)
        #expect(names.subtracting(known) == [])
    }

    @Test
    func missingRulesFailAtTheStart() async {
        await #expect(throws: BadgeRules.NotCompiled.self) {
            try await BadgeRules(compiledRules: repository.appending(path: "build/nothing-here"))
        }
    }
}

/// `policy/testdata/list.json`, the same cases that `opa test` runs, so Rego and Swift can't drift apart.
struct Cases: Decodable {
    /// The badge of each row.
    let list: [String]
    let bowls: Bowls
    let rows: [Row]
    let cases: [Case]

    struct Bowls: Decodable {
        let meal: [String]
        let bring: [Brought]
    }

    struct Brought: Decodable {
        let badge: String
        let food: String?
    }

    /// Whether an entry fits a row of the list, whatever else it fits.
    struct Row: Decodable, Sendable, CustomTestStringConvertible {
        let row: Int
        let entry: Entry
        /// Empty when it doesn't fit. Otherwise the food, or nil for a feeling, a claim or the whole meal.
        let brings: [String?]

        var testDescription: String { "\(row): \(entry)" }
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let entry: Entry
        let badge: String?
        let food: String?

        var testDescription: String { name }
    }

    /// What it doesn't mention is empty.
    struct Entry: Decodable, Sendable {
        let meals: [[String?]]?
        let kept: [String: EntryFacts.Kept]?
        let same_day: [String]?
        let feelings: [Feeling]?
        let claims: [Claim]?
        let wrote: Set<EntryFacts.Word>?
        let came_up: [String]?
        let coloured: [String]?

        struct Feeling: Decodable, Sendable {
            let kind: String
            let is_light: Bool?
            let minutes_after_a_meal: Int?
        }

        struct Claim: Decodable, Sendable {
            let has_percentage: Bool?
        }

        var facts: EntryFacts {
            EntryFacts(
                meals: meals ?? [],
                kept: kept ?? [:],
                sameDay: same_day ?? [],
                feelings: (feelings ?? []).map {
                    .init(kind: $0.kind, isLight: $0.is_light ?? false, minutesAfterAMeal: $0.minutes_after_a_meal)
                },
                claims: (claims ?? []).map { .init(hasPercentage: $0.has_percentage ?? false) },
                wrote: wrote ?? [],
                cameUp: came_up ?? [],
                coloured: coloured ?? []
            )
        }
    }

    static func read() throws -> Cases {
        let file = repository.appending(path: "policy/testdata/list.json")
        return try JSONDecoder().decode(Cases.self, from: Data(contentsOf: file))
    }
}

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // BadgeRulesTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()

private let compiledRules = repository.appending(path: "build/policy")
