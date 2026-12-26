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
        let badge = try await rules.trialBadge(for: trialCase.input)
        #expect(badge == trialCase.badge)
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
            let badge = try await rules.trialBadge(for: bowl)
            found.append(try #require(badge))
        }
        #expect(found == ["iron", "water", "the-route"])
    }

    @Test
    func everyBadgeHasADrawing() throws {
        struct Badge: Decodable {
            let id: String
            let kind: String
        }
        let file = repository.appending(path: "content/badges/badges.json")
        let badges = try JSONDecoder().decode([Badge].self, from: Data(contentsOf: file))
        let knowledge = Set(badges.filter { $0.kind == "knowledge" }.map(\.id))
        let brought = Set(try TrialCase.all().compactMap(\.badge))
        #expect(brought.isSubset(of: knowledge))
    }

    @Test
    func missingRulesFailAtTheStart() async {
        await #expect(throws: (any Error).self) {
            try await BadgeRules(compiledRules: repository.appending(path: "build/nothing-here"))
        }
    }
}

/// One case in `policy/testdata/trial.json`.
struct TrialCase: Decodable, Sendable, CustomTestStringConvertible {
    let name: String
    let input: EntryFacts
    let badge: String?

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
