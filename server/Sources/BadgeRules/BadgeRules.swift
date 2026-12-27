import AST
import Foundation
import Rego

/// Says which knowledge badge an entry brings, and which ones fit it.
///
/// The rules themselves are in `policy/badges.rego`. This only loads them,
/// hands over the facts and reads the answer. Make one when the server starts
/// and share it: loading is slow, asking is fast.
public struct BadgeRules: Sendable {
    private let badge: OPA.Engine.PreparedQuery
    private let fitting: OPA.Engine.PreparedQuery

    /// Fails if the rules aren't there, so a bad build stops when the server
    /// starts and not when someone writes an entry.
    ///
    /// - Parameter folder: what `policy/build.sh` writes to `build/policy/`.
    public init(compiledRules folder: URL) async throws {
        guard FileManager.default.fileExists(atPath: folder.appending(path: "plan.json").path) else {
            throw NotCompiled(folder: folder)
        }
        let engine = OPA.Engine(bundlePaths: [.init(name: "badges", url: folder)])
        let rules = try await engine.preparePolicySet()
        badge = try rules.query("data.badges.badge")
        fitting = try rules.query("data.badges.fitting")
    }

    /// The badge for an entry, or nil when everything that fits is coloured in.
    public func badge(for entry: EntryFacts) async throws -> BroughtBadge? {
        // When no badge fits, the rule has no answer at all.
        try await answer(of: badge, about: entry).map(BroughtBadge.init)
    }

    /// Every badge that fits an entry, coloured in or not, from the top of the list. One can be there twice.
    public func everyBadge(for entry: EntryFacts) async throws -> [BroughtBadge] {
        guard case .array(let all)? = try await answer(of: fitting, about: entry) else {
            throw UnexpectedAnswer()
        }
        return try all.map(BroughtBadge.init)
    }

    /// Comes as `{"result": …}`.
    private func answer(of rule: OPA.Engine.PreparedQuery, about entry: EntryFacts) async throws -> RegoValue? {
        let input = try RegoValue(jsonData: JSONEncoder().encode(entry))
        guard let answer = try await rule.evaluate(input: input).first else { return nil }
        guard case .object(let answered) = answer, let result = answered["result"] else {
            throw UnexpectedAnswer()
        }
        return result
    }

    /// Says nothing about the entry, because errors end up in logs.
    struct UnexpectedAnswer: Error {}

    struct NotCompiled: Error, CustomStringConvertible {
        var folder: URL

        var description: String {
            "No badge rules in \(folder.path). Run policy/build.sh first."
        }
    }
}

/// What an entry brings.
public struct BroughtBadge: Equatable, Sendable {
    public var badge: String
    /// The food that brought it. Nil when a feeling, a claim or the whole meal did.
    public var food: String?

    public init(badge: String, food: String?) {
        self.badge = badge
        self.food = food
    }
}

extension BroughtBadge {
    /// Such as `{"badge": "iron", "food": "beef"}`.
    fileprivate init(_ answer: RegoValue) throws {
        guard case .object(let fields) = answer, case .string(let badge)? = fields["badge"] else {
            throw BadgeRules.UnexpectedAnswer()
        }
        switch fields["food"] {
        case .string(let food): self.init(badge: badge, food: food)
        case .null: self.init(badge: badge, food: nil)
        default: throw BadgeRules.UnexpectedAnswer()
        }
    }
}
