import API

/// Where the first badge sends a meal, only there with `FIRST_BADGE=true`. It saves nothing
/// and logs nothing that someone wrote. The question is answered at `/api/answers`, like
/// every question of the book.
extension Handlers {
    func writeEntry(_ input: Operations.WriteEntry.Input) -> Operations.WriteEntry.Output {
        guard let firstBadge else { return .notFound }
        switch input.body {
        case .json(let entry):
            guard entry.words.utf16.count <= NewEntry.longest else { return .unprocessableContent }
            return .ok(.init(body: .json(firstBadge.reply(to: entry))))
        }
    }
}

typealias NewEntry = Components.Schemas.NewEntry
typealias EntryReply = Components.Schemas.EntryReply
typealias FoundFood = Components.Schemas.FoundFood
typealias FoundBadge = Components.Schemas.FoundBadge

extension NewEntry {
    static let longest = 500
}

extension FirstBadgeContent {
    func reply(to entry: NewEntry) -> EntryReply {
        // Before anything else.
        if emergency.isIn(entry.words) {
            return EntryReply(emergency: emergency.reply, foods: [])
        }

        let foods = self.foods.foods(in: entry.words).map {
            FoundFood(id: $0.food, start: $0.start, length: $0.length)
        }
        guard
            let pick = TrialBadge.pick(foods: foods.map(\.id), found: entry.found),
            let badge = book.section(pick.badge)
        else {
            return EntryReply(foods: foods)
        }
        return EntryReply(
            foods: foods,
            badge: FoundBadge(
                id: pick.badge,
                name: badge.name,
                summary: badge.lesson.summary,
                question: badge.lesson.question.example.text,
                choices: badge.choices,
                broughtBy: foods.first { $0.id == pick.food }
            )
        )
    }
}
