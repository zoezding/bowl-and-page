import API
import BadgeRules
import Foundation

typealias PickBadge = @Sendable (EntryFacts) async throws -> BroughtBadge?

/// Answers every address in `openapi.yaml`. Without an answer for one of them, this doesn't
/// compile. The answers of the book, the diary and the first badge are in their own folders.
struct Handlers: APIProtocol {
    var book: Book
    /// Nil on the live site, because it can't recognise signs of a hard time yet.
    var firstBadge: FirstBadgeContent?
    /// The badge an entry brings, decided by the rules in `policy/`.
    var trialBadge: PickBadge
    /// Takes the database check as a closure, so tests can run without a database.
    var isDatabaseUp: @Sendable () async -> Bool
    var findInvite: FindInvite
    var diary: any Diary
    var safety: SafetyMessages
    var replies: Replies
    /// Lets Claude sort an entry that is saved. It asks the second closure before it deletes one.
    var sortEntry: @Sendable (UUID, @escaping @Sendable () -> Bool) async -> EntrySorter.Result
    /// After this, whoever wrote it hears that it's still being sorted.
    var patience: Duration = .seconds(10)

    func getHealth(_ input: Operations.GetHealth.Input) async -> Operations.GetHealth.Output {
        await isDatabaseUp() ? .ok : .serviceUnavailable
    }

    /// Signing in brings the last answer, `member`.
    func getSession(_ input: Operations.GetSession.Input) async throws -> Operations.GetSession.Output {
        if let browser = Visitor.current.browser, let trial = try await diary.trial(in: browser, at: .now) {
            return .ok(.init(body: .json(.init(who: .trial, left: trial.left, keptUntil: trial.keptUntil))))
        }
        guard let code = Visitor.current.invite, let invite = try await findInvite(code) else {
            return .ok(.init(body: .json(.init(who: .stranger))))
        }
        // Without the name: this may be someone else who has the link.
        guard !invite.isTaken else {
            return .ok(.init(body: .json(.init(who: .taken))))
        }
        let seat = Components.Schemas.Seat(name: invite.name, line: invite.line, foods: invite.foods)
        let left = try await diary.left(with: code, at: .now)
        return .ok(.init(body: .json(.init(who: .guest, seat: seat, left: left))))
    }
}
