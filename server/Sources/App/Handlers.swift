import API
import BadgeRules

/// Answers every address in `openapi.yaml`. Without an answer for one of them, this doesn't
/// compile. The answers of the book and of the first badge are in their own folders.
struct Handlers: APIProtocol {
    var book: Book
    /// Nil on the live site, because it can't recognise signs of a hard time yet.
    var firstBadge: FirstBadgeContent?
    /// The badge an entry brings, decided by the rules in `policy/`.
    var trialBadge: @Sendable (EntryFacts) async throws -> BroughtBadge?
    /// Takes the database check as a closure, so tests can run without a database.
    var isDatabaseUp: @Sendable () async -> Bool
    var findInvite: FindInvite

    func getHealth(_ input: Operations.GetHealth.Input) async -> Operations.GetHealth.Output {
        await isDatabaseUp() ? .ok : .serviceUnavailable
    }

    /// The trial and signing in bring the other answers.
    func getSession(_ input: Operations.GetSession.Input) async throws -> Operations.GetSession.Output {
        guard let code = Visitor.invite, let invite = try await findInvite(code) else {
            return .ok(.init(body: .json(.init(who: .stranger))))
        }
        // Without the name: this may be someone else who has the link.
        guard !invite.isTaken else {
            return .ok(.init(body: .json(.init(who: .taken))))
        }
        let seat = Components.Schemas.Seat(name: invite.name, line: invite.line, foods: invite.foods)
        return .ok(.init(body: .json(.init(who: .guest, seat: seat))))
    }
}
