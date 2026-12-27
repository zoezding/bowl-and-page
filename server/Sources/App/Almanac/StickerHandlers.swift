import API
import Foundation

/// The badges someone coloured in. In the book they are stickers.
extension Handlers {
    func getBadges(_ input: Operations.GetBadges.Input) async throws -> Operations.GetBadges.Output {
        var theirs: Badges?
        if let browser = Visitor.current.browser {
            theirs = try await diary.badges(in: browser, at: .now)
        }
        return .ok(.init(body: .json(inTheBook(theirs ?? Badges()))))
    }

    private func inTheBook(_ badges: Badges) -> Components.Schemas.Badges {
        .init(
            coloured: badges.coloured.map { badge in
                let quote = mayQuote(for: badge.id, in: badges) ? badge.broughtBy : nil
                return .init(
                    id: badge.id, date: badge.date, broughtBy: quote.map { .init($0) }, hidden: book.hiddenBadge(badge.id))
            },
            waiting: badges.waiting.map { badge in
                let isNamed = questions.isAboutMeal(badge.id) && mayQuote(for: badge.id, in: badges)
                let meal = isNamed ? badge.meal : nil
                let name = meal.flatMap { questions.inSentence($0.dish) ?? $0.food.flatMap(questions.inSentence) }
                return .init(
                    id: badge.id,
                    heard: questions.isAboutClaim(badge.id) ? true : nil,
                    meal: meal.flatMap { meal in name.map { .init(date: meal.date, name: $0) } }
                )
            },
            leftOut: badges.leftOut,
            keptUntil: badges.keptUntil,
            stopped: badges.areStopped ? true : nil
        )
    }

    func changeBadge(_ input: Operations.ChangeBadge.Input) async throws -> Operations.ChangeBadge.Output {
        guard case .json(let change) = input.body, book.isFood(input.path.id), let browser = Visitor.current.browser,
            try await diary.leaveOut(input.path.id, change.leftOut, in: browser, at: .now)
        else { return .notFound }
        return .noContent
    }

    /// For the back of the book.
    func getFoodDays(_ input: Operations.GetFoodDays.Input) async throws -> Operations.GetFoodDays.Output {
        guard book.isFood(input.path.id) else { return .notFound }
        var quotes: [Badges.Quote] = []
        if let browser = Visitor.current.browser {
            quotes = try await diary.entries(with: input.path.id, in: browser, at: .now)
        }
        return .ok(.init(body: .json(quotes.map { .init($0) })))
    }

    func getMargin(_ input: Operations.GetMargin.Input) async throws -> Operations.GetMargin.Output {
        let section = input.path.section
        guard book.section(section) != nil else { return .notFound }
        var margin: Margin?
        if let browser = Visitor.current.browser {
            margin = try await diary.margin(
                of: section, aboutMeals: questions.isAboutMeal(section), in: browser, at: .now)
        }
        guard let margin else { return .ok(.init(body: .json(.init()))) }
        let latest = questions.staysOnExample(section, with: margin.healthNotes) ? nil : margin.latest
        return .ok(
            .init(
                body: .json(
                    .init(
                        latest: latest.map { .init($0) },
                        isMeal: latest.map { _ in margin.isMeal },
                        day: latest.flatMap { _ in margin.day },
                        time: latest.flatMap { _ in margin.time },
                        note: margin.note
                    ))))
    }

    func changeMargin(_ input: Operations.ChangeMargin.Input) async throws -> Operations.ChangeMargin.Output {
        guard case .json(let change) = input.body, change.note.utf16.count <= Entry.longest
        else { return .unprocessableContent }
        let section = input.path.section
        guard book.section(section) != nil, let browser = Visitor.current.browser,
            try await diary.write(change.note, inMarginOf: section, in: browser, at: .now)
        else { return .notFound }
        return .noContent
    }

    /// Not when the section matters for something they mentioned, such as a pregnancy. Then it is only
    /// about the example.
    private func mayQuote(for badge: String, in badges: Badges) -> Bool {
        !questions.staysOnExample(badge, with: badges.healthNotes)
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

extension Book {
    /// Only for someone who has it.
    func hiddenBadge(_ id: String) -> Components.Schemas.HiddenBadge? {
        hidden[id].map { .init(id: id, name: $0.name, why: $0.why) }
    }
}

extension Components.Schemas.Quote {
    init(_ quote: Badges.Quote) {
        self.init(date: quote.date, words: quote.words)
    }
}

extension Components.Schemas.Kept {
    init(_ kept: Kept) {
        self.init(date: kept.date, until: kept.until)
    }
}
