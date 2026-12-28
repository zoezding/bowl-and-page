import API
import Foundation

/// Answers every address in `openapi.yaml`. Without an answer for one of them, this doesn't
/// compile. The answers of the book and the diary are in their own folders.
struct Handlers: APIProtocol {
    var book: Book
    var questions: QuestionPicker
    var challengeQuestions: ChallengeQuestions
    /// Takes the database check as a closure, so tests can run without a database.
    var isDatabaseUp: @Sendable () async -> Bool
    var findInvite: FindInvite
    var diary: any Diary
    /// Whoever collects their first sticker in the book gets a record.
    var newReaders = NewPeople(perAddress: 20)
    /// Whoever writes without an account starts a trial. This only counts once the site is open to everyone.
    var newTrials = NewPeople(perAddress: 20, inAll: 200)
    /// Whether everyone who lives in one of our countries gets in. Until Zoe opens the site, only her friends do.
    var isOpen = false
    /// Nil until Zoe has set the two values from Google.
    var google: Google? = nil
    /// Nil until Zoe has set its token.
    var friendsBot: FriendsBot? = nil
    /// Whether Settings offers the email on Mondays. Not until Zoe has set the key of Resend.
    var canEmail = false
    var safety: SafetyMessages
    var replies: Replies
    var headlines: Headlines
    /// The words that are in a page before its code runs.
    var pages: ReadyMadePages
    /// Lets Claude sort an entry that is saved. It asks the second closure before it deletes one.
    var sortEntry: @Sendable (UUID, @escaping @Sendable () -> Bool) async -> EntrySorter.Result
    /// Comes back at once, whether or not it reaches her.
    var tellZoe: @Sendable (String) -> Void = { _ in }
    /// After this, whoever wrote it hears that it's still being sorted.
    var patience: Duration = .seconds(10)

    func getHealth(_ input: Operations.GetHealth.Input) async -> Operations.GetHealth.Output {
        await isDatabaseUp() ? .ok : .serviceUnavailable
    }

    func getSession(_ input: Operations.GetSession.Input) async throws -> Operations.GetSession.Output {
        var session = try await session()
        // Left out until then, so the page says "Sign-ups open later."
        session.canSignIn = google == nil ? nil : true
        session.isOpen = isOpen ? true : nil
        return .ok(.init(body: .json(session)))
    }

    private func session() async throws -> Components.Schemas.Session {
        if let browser = Visitor.current.browser, let owner = try await diary.owner(in: browser, at: .now) {
            switch owner {
            case .onTrial(let trial): return .init(who: .trial, left: trial.left, keptUntil: trial.keptUntil)
            case .member(let hasTicked, let invite, let suggestsTelegram):
                return .init(
                    who: .member, seat: invite.map(Components.Schemas.Seat.init), needsTicks: hasTicked ? nil : true,
                    suggestsTelegram: suggestsTelegram && friendsBot?.name != nil ? true : nil
                )
            }
        }
        let code = Visitor.current.invite
        var invite: Invite?
        if let code { invite = try await findInvite(code) }
        // Without the name: this may be someone else who has the link.
        let isTaken = invite?.isTaken ?? false
        if !isOpen {
            guard invite != nil else { return .init(who: .stranger) }
            guard !isTaken else { return .init(who: .taken) }
        }
        let seat = isTaken ? nil : invite.map(Components.Schemas.Seat.init)
        return .init(who: .guest, seat: seat, left: try await diary.left(with: code, at: .now))
    }
}

extension Components.Schemas.Seat {
    init(_ invite: Invite) {
        self.init(name: invite.name, line: invite.line, foods: invite.foods)
    }
}
