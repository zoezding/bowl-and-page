import AST
import Foundation
import Rego

/// Picks the knowledge badge that an entry brings.
///
/// The rules themselves are in `policy/badges.rego`. This only loads them,
/// hands over the facts and reads the answer. Make one when the server starts
/// and share it: loading is slow, asking is fast.
public struct BadgeRules: Sendable {
    private let trialRule: OPA.Engine.PreparedQuery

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
        trialRule = try rules.query("data.badges.trial_badge")
    }

    /// The badge for one of the three trial entries, or nil when nothing new fits.
    public func trialBadge(for entry: EntryFacts) async throws -> BroughtBadge? {
        let input = try RegoValue(jsonData: JSONEncoder().encode(entry))
        let answers = try await trialRule.evaluate(input: input)

        // When no badge fits, the rule has no answer at all.
        guard let answer = answers.first else { return nil }

        // Otherwise there is one answer: {"result": {"badge": "iron", "food": "beef"}}.
        guard case .object(let answered) = answer,
            case .object(let fields)? = answered["result"],
            case .string(let badge)? = fields["badge"],
            let food = fields["food"]
        else {
            throw UnexpectedAnswer()
        }
        switch food {
        case .string(let food): return BroughtBadge(badge: badge, food: food)
        case .null: return BroughtBadge(badge: badge, food: nil)
        default: throw UnexpectedAnswer()
        }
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
