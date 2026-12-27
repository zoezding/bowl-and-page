import API
import EntryReader
import Foundation

/// The question that comes with the badge of an entry, and the answers to it. Never log what someone
/// wrote: a choice can be their own words.
extension Handlers {
    /// Saves the answer. A right one colours the badge in.
    func answerAboutEntry(
        _ new: NewAnswer, _ lesson: Lesson
    ) async throws -> Operations.AnswerQuestion.Output {
        guard let entry = new.entry.flatMap({ UUID(uuidString: $0) }), let browser = Visitor.current.browser else {
            return .notFound
        }
        let own = try await diary.ownQuestion(for: new.badge, of: entry, in: browser, at: .now)
        let id = new.question ?? "\(new.badge)-book"
        guard let question = questions.question(id, for: new.badge, own: own) else {
            return .unprocessableContent
        }
        let choice = new.choice.flatMap { question.choice($0) }
        guard new.choice == nil || choice != nil else { return .unprocessableContent }

        let answer = Answer(
            entry: entry, badge: new.badge, question: id, choice: new.choice, isRight: choice?.isRight ?? false
        )
        guard try await diary.save(answer, in: browser, at: .now) else { return .notFound }
        return .ok(.init(body: .json(.init(choice, of: lesson))))
    }

    /// The badge of an entry with the question that is up next. It never says which choice is right.
    func asked(
        _ badge: EntryBadge, healthNotes: Set<EntryReading.HealthNote>
    ) -> Components.Schemas.EntryBadge? {
        guard let section = book.section(badge.id) else { return nil }
        let own = questions.staysOnExample(badge.id, with: healthNotes) ? nil : badge.ownQuestion
        // Once it's in colour, "Answer again" starts over.
        let left = badge.colouredOn == nil ? badge.answers.filter { !$0.isRight } : []
        // The one about these words is new, even when another entry already brought the badge.
        let isNew = left.allSatisfy(\.isElsewhere)
        guard
            let question = isNew && own != nil
                ? own
                : left.isEmpty
                    ? questions.fromBook(for: badge.id)
                    : questions.next(for: badge.id, after: left.map(\.question))
        else { return nil }

        // What they chose, unless a health note came later.
        let right = badge.answers.first { $0.isRight && !$0.isElsewhere }.flatMap { given in
            given.choice.flatMap { questions.question(given.question, for: badge.id, own: own)?.choice($0) }
        }
        let lesson = section.lesson
        return .init(
            id: badge.id,
            name: section.name,
            summary: lesson.summary,
            question: .init(
                id: question.id,
                text: question.text,
                choices: question.choices.map { .init(word: $0.words, place: place(of: $0)) }
            ),
            broughtBy: badge.broughtBy.map { .init(start: $0.start, length: $0.length) },
            coloured: badge.colouredOn.map {
                .init(
                    date: $0,
                    lesson: right?.says.map { [$0] } ?? lesson.example,
                    sources: lesson.sources.map { .init($0) },
                    learned: right.flatMap(place(of:))
                )
            }
        )
    }
}

/// Nil for a button.
private func place(of choice: Question.Choice) -> Components.Schemas.Place? {
    choice.startsAt.map { .init(start: $0, length: choice.words.utf16.count) }
}
