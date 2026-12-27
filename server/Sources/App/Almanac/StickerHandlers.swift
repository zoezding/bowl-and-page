import API
import Foundation

/// The badges someone coloured in. In the book they are stickers.
extension Handlers {
    func getBadges(_ input: Operations.GetBadges.Input) async throws -> Operations.GetBadges.Output {
        var theirs: Badges?
        if let browser = Visitor.current.browser {
            theirs = try await diary.badges(in: browser, at: .now)
        }
        return .ok(.init(body: .json(.init(theirs ?? Badges()))))
    }

    /// A right answer in the book colours the badge in. Nothing else is kept, so whoever only reads, or only
    /// answers wrong, leaves nothing behind.
    func answerInTheBook(
        _ new: NewAnswer, _ lesson: Lesson
    ) async throws -> Operations.AnswerQuestion.Output {
        guard let choice = new.choice.flatMap({ questions.fromBook(for: new.badge)?.choice($0) }) else {
            return .unprocessableContent
        }
        var reply = AnswerReply(choice, of: lesson)
        if choice.isRight {
            reply.kept = try await keep(new.badge, from: timeZone(ofBrowser: new.timeZone)).map { .init($0) }
        }
        return .ok(.init(body: .json(reply)))
    }

    /// Someone we know nothing about gets a record for seven days, and their browser the key to it. Nil when
    /// too many came from their address today.
    private func keep(_ badge: String, from timeZone: TimeZone) async throws -> Kept? {
        let visitor = Visitor.current
        if let browser = visitor.browser,
            let kept = try await diary.colour(badge, in: browser, from: timeZone, at: .now)
        {
            return kept
        }
        guard newReaders.letIn(from: visitor.address) else { return nil }
        let (browser, kept) = try await diary.addReader(colouring: badge, from: timeZone, at: .now)
        visitor.newBrowser.token = browser
        return kept
    }
}

extension Components.Schemas.Badges {
    init(_ badges: Badges) {
        self.init(
            coloured: badges.coloured.map { .init(id: $0.id, date: $0.date) },
            keptUntil: badges.keptUntil,
            stopped: badges.areStopped ? true : nil
        )
    }
}

extension Components.Schemas.Kept {
    init(_ kept: Kept) {
        self.init(date: kept.date, until: kept.until)
    }
}
