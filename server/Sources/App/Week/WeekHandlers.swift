import API

extension Handlers {
    func getWeek(_ input: Operations.GetWeek.Input) async throws -> Operations.GetWeek.Output {
        let date = input.path.date == "latest" ? nil : input.path.date
        guard let browser = Visitor.current.browser,
            let week = try await diary.week(with: date, in: browser, at: .now)
        else {
            return .notFound
        }
        return .ok(.init(body: .json(shown(week))))
    }

    func finishWeek(_ input: Operations.FinishWeek.Input) async throws -> Operations.FinishWeek.Output {
        guard let browser = Visitor.current.browser,
            let week = try await diary.week(with: input.path.date, in: browser, at: .now),
            // One that goes on, or that has only two days, says nothing yet.
            shown(week).counts != nil
        else {
            return .notFound
        }
        try await diary.give(.aWeekInWords, to: browser, at: .now)
        return .noContent
    }

    func seeThroughHeadline(
        _ input: Operations.SeeThroughHeadline.Input
    ) async throws -> Operations.SeeThroughHeadline.Output {
        guard let browser = Visitor.current.browser,
            let week = try await diary.week(with: input.path.date, in: browser, at: .now),
            shown(week).headline != nil
        else {
            return .notFound
        }
        try await diary.give(.headlineHunter, to: browser, at: .now)
        return .noContent
    }

    func keepQuestion(_ input: Operations.KeepQuestion.Input) async throws -> Operations.KeepQuestion.Output {
        guard case .json(let body) = input.body, let browser = Visitor.current.browser,
            let week = try await diary.week(with: input.path.date, in: browser, at: .now),
            shown(week).notice?.inToday != nil
        else {
            return .notFound
        }
        try await diary.keepQuestion(from: body.inToday ? week.days[0].date : nil, in: browser, at: .now)
        return .noContent
    }

    func shown(_ week: Week) -> Components.Schemas.Week {
        let sentences = WeekSentences(book: book, questions: questions)
        let facts = WeekFacts(week, questions: questions)
        let counts = facts.flatMap { facts in
            // Claude's words, as long as every one of them is still true.
            week.summary.flatMap { try? sentences.pieces(of: $0, from: facts) } ?? sentences.counts(facts)
        }
        var notice = facts.flatMap(sentences.notice)
        notice?.inToday = week.isInToday
        return .init(
            days: week.days.map { shown($0, with: sentences) },
            weeks: week.weeks,
            counts: counts,
            tooFew: facts.flatMap(sentences.tooFew),
            notice: notice,
            headline: counts == nil ? nil : headlines.headline(ofWeekFrom: week.days[0].date),
            stopped: week.areBadgesStopped ? true : nil
        )
    }

    private func shown(_ day: Week.Day, with sentences: WeekSentences) -> Components.Schemas.WeekDay {
        .init(
            date: day.date,
            badges: day.badges.compactMap { id in book.section(id).map { .init(id: id, name: $0.name) } },
            entries: day.entries.map { entry in
                .init(
                    words: entry.words, time: entry.time,
                    meals: entry.meals.map { meal in
                        .init(
                            time: meal.time,
                            foods: meal.foods.compactMap { questions.table[$0.id] }
                                .filter { $0.badge != nil || $0.group.section != nil }
                                .map { food in
                                    .init(
                                        badge: food.badge, name: food.badge.flatMap { sentences.names[$0] },
                                        group: food.group.section)
                                })
                    },
                    feelings: entry.feelings.map {
                        .init(words: $0.words, time: $0.time, after: $0.meal.flatMap(sentences.name))
                    })
            })
    }
}
