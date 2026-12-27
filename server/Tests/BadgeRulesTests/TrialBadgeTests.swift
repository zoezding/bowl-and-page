import EntryReader
import Foundation
import Testing

@testable import BadgeRules

/// Run `policy/build.sh` first. These tests read the rules it compiles.
@Suite
struct TrialBadgeTests {
    /// The same cases that `opa test` runs, so Rego and Swift can't drift apart.
    @Test(arguments: try TrialCase.all())
    func bringsTheSameBadgeAsRego(_ trialCase: TrialCase) async throws {
        let rules = try await BadgeRules(compiledRules: compiledRules)
        let brought = try await rules.trialBadge(for: trialCase.input)
        #expect(brought == trialCase.badge.map { BroughtBadge(badge: $0, food: trialCase.food) })
    }

    @Test
    func threeBowlsOfBeefNoodleSoup() async throws {
        let rules = try await BadgeRules(compiledRules: compiledRules)
        var found: [String] = []
        for _ in 1...3 {
            let bowl = EntryFacts(
                foods: ["beef", "noodles", "broth", "egg", "bok-choy"],
                feelings: [],
                hasClaim: false,
                found: found
            )
            let brought = try await rules.trialBadge(for: bowl)
            found.append(try #require(brought).badge)
        }
        #expect(found == ["iron", "water", "the-route"])
    }

    /// A name that is spelled wrong in the rules fits nothing, and nobody would notice.
    @Test
    func everyNameInTheRulesExists() throws {
        struct Named: Decodable {
            let id: String
            let kind: String?
        }
        func read(_ path: String) throws -> [Named] {
            let file = repository.appending(path: path)
            return try JSONDecoder().decode([Named].self, from: Data(contentsOf: file))
        }
        let badges = try read("content/badges/badges.json").filter { $0.kind == "knowledge" }.map(\.id)
        let foods = try read("content/foods.json").map(\.id)
        let feelings = EntryReading.Feeling.Kind.allCases.map(\.rawValue)

        // Everything between quotes, except the names of the fields, which a colon follows.
        let rules = try String(contentsOf: repository.appending(path: "policy/badges.rego"), encoding: .utf8)
        let names = Set(rules.matches(of: /"([a-z_-]+)"(?!:)/).map { String($0.output.1) })
        #expect(names.count > 40)
        #expect(names.subtracting(badges).subtracting(foods).subtracting(feelings) == [])
    }

    @Test
    func missingRulesFailAtTheStart() async {
        await #expect(throws: BadgeRules.NotCompiled.self) {
            try await BadgeRules(compiledRules: repository.appending(path: "build/nothing-here"))
        }
    }
}

/// One case in `policy/testdata/trial.json`.
struct TrialCase: Decodable, Sendable, CustomTestStringConvertible {
    let name: String
    let input: EntryFacts
    let badge: String?
    /// The food that brought it, or nil when a feeling, a claim or the whole meal did.
    let food: String?

    var testDescription: String { name }

    static func all() throws -> [TrialCase] {
        struct File: Decodable {
            let trial_cases: [TrialCase]
        }
        let file = repository.appending(path: "policy/testdata/trial.json")
        return try JSONDecoder().decode(File.self, from: Data(contentsOf: file)).trial_cases
    }
}

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // BadgeRulesTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()

private let compiledRules = repository.appending(path: "build/policy")
