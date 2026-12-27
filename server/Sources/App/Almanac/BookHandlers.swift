import API

/// The addresses of the Food Almanac. They are the same for everyone, except for an answer about an entry.
extension Handlers {
    func getChapters(_ input: Operations.GetChapters.Input) -> Operations.GetChapters.Output {
        .ok(.init(body: .json(book.chapters.map { .init($0, in: book) })))
    }

    func getFoods(_ input: Operations.GetFoods.Input) -> Operations.GetFoods.Output {
        .ok(.init(body: .json(book.foods.map { .init($0) })))
    }

    func getSection(_ input: Operations.GetSection.Input) -> Operations.GetSection.Output {
        let id = input.path.section
        guard let section = book.section(id) else { return .notFound }
        return .ok(.init(body: .json(.init(id: id, section))))
    }

    /// Not in the section, because these words say more about the answer than its text does.
    func getAnimation(_ input: Operations.GetAnimation.Input) -> Operations.GetAnimation.Output {
        guard let animation = book.section(input.path.section)?.lesson.animation else { return .notFound }
        let words = Components.Schemas.Animation(
            spoken: animation.lines.map(\.text),
            written: animation.drawn ?? []
        )
        return .ok(.init(body: .json(words)))
    }

    func answerQuestion(
        _ input: Operations.AnswerQuestion.Input
    ) async throws -> Operations.AnswerQuestion.Output {
        switch input.body {
        case .json(let new):
            guard let lesson = book.section(new.badge)?.lesson else { return .notFound }
            guard new.entry != nil else {
                guard let choice = new.choice.flatMap({ questions.fromBook(for: new.badge)?.choice($0) }) else {
                    return .unprocessableContent
                }
                return .ok(.init(body: .json(.init(choice, of: lesson))))
            }
            return try await answerAboutEntry(new, lesson)
        }
    }
}

typealias NewAnswer = Components.Schemas.NewAnswer
typealias AnswerReply = Components.Schemas.AnswerReply

extension AnswerReply {
    /// - Parameter choice: nil when they skipped the question.
    init(_ choice: Question.Choice?, of lesson: Lesson) {
        guard let choice, choice.isRight else {
            self.init(right: false, hint: choice?.says)
            return
        }
        self.init(
            right: true,
            lesson: choice.says.map { [$0] } ?? lesson.example,
            sources: lesson.sources.map { .init($0) }
        )
    }
}

// MARK: - From the book to the API

// Every field is named here, even where both sides look the same. That way a field that
// changes its name in `openapi.yaml` stops the server from compiling. A new one that can
// be missing doesn't, so remember to fill it in here.

extension Components.Schemas.Chapter {
    init(_ chapter: BookChapter, in book: Book) {
        self.init(
            number: chapter.number,
            name: chapter.name,
            opening: chapter.opening,
            closing: chapter.closing,
            sections: chapter.sections.compactMap { id in
                book.section(id).map { .init(id: id, name: $0.name) }
            },
            bowl: chapter.bowl.map { .init($0) },
            figure: chapter.figure.map { .init($0) }
        )
    }
}

extension Components.Schemas.Bowl {
    init(_ bowl: Bowl) {
        self.init(
            title: bowl.title,
            mats: bowl.mats,
            foods: bowl.foods.map {
                .init(word: $0.word, picture: $0.picture, mat: $0.mat, hint: $0.hint)
            },
            done: bowl.done
        )
    }
}

extension Components.Schemas.Figure {
    init(_ figure: Figure) {
        self.init(
            kind: .init(figure.kind),
            title: figure.title,
            start: figure.start,
            note: figure.note,
            foods: figure.foods.map { .init(word: $0.word, picture: $0.picture) },
            places: figure.places,
            package: figure.package.map { .init($0) },
            headline: figure.headline.map { .init($0) },
            asks: figure.asks.map { .init($0) }
        )
    }
}

extension Components.Schemas.Figure.KindPayload {
    init(_ kind: Figure.Kind) {
        switch kind {
        case .nutrients: self = .nutrients
        case .hours: self = .hours
        case .glass: self = .glass
        case .package: self = .package
        case .headline: self = .headline
        }
    }
}

extension Components.Schemas.Ask {
    init(_ ask: Figure.Ask) {
        self.init(
            name: ask.name,
            says: ask.says,
            leadsTo: ask.leadsTo,
            strong: ask.strong,
            light: ask.light,
            at: ask.at,
            taken: ask.taken,
            brings: ask.brings,
            shows: ask.shows
        )
    }
}

extension Components.Schemas.Package {
    init(_ package: Figure.Package) {
        self.init(
            name: package.name,
            claim: package.claim,
            symbol: package.symbol,
            serving: package.serving,
            table: package.table.map {
                .init(name: $0.name, amount: $0.amount, percent: $0.percent)
            },
            rule: package.rule,
            ingredients: package.ingredients,
            allergens: package.allergens
        )
    }
}

extension Components.Schemas.Headline {
    init(_ headline: Figure.Headline) {
        self.init(
            text: headline.text,
            after: headline.after,
            groups: headline.groups.map { .init(name: $0.name, count: $0.count, of: $0.of) }
        )
    }
}

extension Components.Schemas.Food {
    init(_ food: BookFood) {
        self.init(
            id: food.id,
            name: food.name,
            fact: food.fact,
            source: food.source.map { .init($0) },
            sections: food.sections
        )
    }
}

/// A section as readers get it. It never says which choice is right, and has no hint.
extension Components.Schemas.Section {
    init(id: String, _ section: BookSection) {
        let lesson = section.lesson
        let question = lesson.question.example
        self.init(
            id: id,
            chapter: section.chapter,
            name: section.name,
            summary: lesson.summary,
            text: lesson.example,
            mats: (lesson.mats ?? []).map { .init($0) },
            crowd: lesson.crowd?.map { .init(count: $0.count, word: $0.word, says: $0.says) },
            tryIt: lesson.tryIt.map { .init(text: $0.text, how: $0.how, right: $0.right) },
            rubOff: lesson.rubOff,
            words: (lesson.words ?? []).filter(\.opensSomething).map { .init($0) },
            question: question.text,
            choices: section.choices.map { .init(word: $0, picture: question.pictures?[$0]) },
            card: lesson.card.map { .init($0) },
            sources: lesson.sources.map { .init($0) }
        )
    }
}

extension Components.Schemas.Mat {
    init(_ mat: Lesson.Mat) {
        self.init(
            name: mat.name,
            share: mat.share,
            beside: mat.beside,
            holds: mat.holds.map {
                .init(word: $0.word, picture: $0.picture, says: $0.says, practice: $0.practice)
            }
        )
    }
}

extension Components.Schemas.Word {
    init(_ word: Lesson.Word) {
        self.init(
            word: word.word,
            says: word.says,
            table: word.table?.map { .init(words: $0.words, means: $0.means, section: $0.section) },
            leadsTo: word.leadsTo,
            page: word.page
        )
    }
}

extension Components.Schemas.Card {
    init(_ card: Lesson.Card) {
        self.init(title: card.title, text: card.text, sources: card.sources.map { .init($0) })
    }
}

extension Components.Schemas.Source {
    init(_ source: Lesson.Source) {
        self.init(name: source.name, url: source.url)
    }
}
