import Foundation
import Testing

@testable import BadgeRules

/// The same cases that `opa test` runs, so Rego and Swift can't drift apart.
@Suite
struct TrialBadgeTests {
    @Test(arguments: try TrialCase.all())
    func bringsTheSameBadgeAsRego(_ trialCase: TrialCase) async throws {
        let rules = try await BadgeRules(compiledRules: repository.appending(path: "build/policy"))
        let badge = try await rules.trialBadge(for: trialCase.input)
        #expect(badge == trialCase.badge)
    }

    @Test
    func threeBowlsOfBeefNoodleSoup() async throws {
        let rules = try await BadgeRules(compiledRules: repository.appending(path: "build/policy"))
        var found: [String] = []
        for _ in 1...3 {
            let bowl = EntryFacts(
                foods: ["beef", "noodles", "broth", "egg", "bok-choy"],
                feelings: [],
                hasClaim: false,
                found: found
            )
            found.append(try #require(await rules.trialBadge(for: bowl)))
        }
        #expect(found == ["iron", "water", "the-route"])
    }
}

struct TrialCase: Decodable, Sendable, CustomTestStringConvertible {
    let name: String
    let input: EntryFacts
    let badge: String?

    var testDescription: String { name }

    static func all() throws -> [TrialCase] {
        struct File: Decodable {
            let trial_cases: [TrialCase]
        }
        let data = try Data(contentsOf: repository.appending(path: "policy/testdata/trial.json"))
        return try JSONDecoder().decode(File.self, from: data).trial_cases
    }
}

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // BadgeRulesTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
