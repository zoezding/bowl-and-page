import AST
import Foundation
import Rego

/// Picks the knowledge badge that an entry brings.
///
/// The rules themselves are in `policy/badges.rego`. This only loads them,
/// hands over the facts and reads the answer. Make one when the server starts
/// and share it: loading is slow, asking is fast.
public struct BadgeRules: Sendable {
    private let trialBadge: OPA.Engine.PreparedQuery

    /// - Parameter folder: what `policy/build.sh` writes to `build/policy/`.
    public init(compiledRules folder: URL) async throws {
        var engine = OPA.Engine(bundlePaths: [.init(name: "badges", url: folder)])
        trialBadge = try await engine.prepareForEvaluation(query: "data.badges.trial_badge")
    }

    /// The badge for one of the three trial entries, or nil when nothing new fits.
    public func trialBadge(for entry: EntryFacts) async throws -> String? {
        let input = try RegoValue(jsonData: JSONEncoder().encode(entry))
        let answers = try await trialBadge.evaluate(input: input)

        // An undefined rule gives no answer at all.
        guard let answer = answers.first else { return nil }
        guard case .object(let fields) = answer, case .string(let badge)? = fields["result"] else {
            throw UnexpectedAnswer()
        }
        return badge
    }

    struct UnexpectedAnswer: Error {}
}
