import API
import BadgeRules

/// Where the first badge sends a meal, only there with `FIRST_BADGE=true`. It saves nothing
/// and logs nothing that someone wrote. The question is answered at `/api/answers`, like
/// every question of the book.
extension Handlers {
    func writeEntry(_ input: Operations.WriteEntry.Input) async throws -> Operations.WriteEntry.Output {
        guard let firstBadge else { return .notFound }
        switch input.body {
        case .json(let entry):
            guard entry.words.utf16.count <= NewEntry.longest else { return .unprocessableContent }
            return .ok(.init(body: .json(try await firstBadge.reply(to: entry, trialBadge: trialBadge))))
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
    func reply(
        to entry: NewEntry,
        trialBadge: (EntryFacts) async throws -> BroughtBadge?
    ) async throws -> EntryReply {
        // Before anything else.
        if emergency.isIn(entry.words) {
            return EntryReply(emergency: emergency.reply, foods: [])
        }

        let foods = self.foods.foods(in: entry.words).map {
            FoundFood(id: $0.food, start: $0.start, length: $0.length)
        }
        // This page only looks for foods. The reading by Claude brings feelings and claims.
        let facts = EntryFacts(foods: foods.map { $0.id }, feelings: [], hasClaim: false, found: entry.found)
        guard let brought = try await trialBadge(facts), let badge = book.section(brought.badge) else {
            return EntryReply(foods: foods)
        }
        return EntryReply(
            foods: foods,
            badge: FoundBadge(
                id: brought.badge,
                name: badge.name,
                summary: badge.lesson.summary,
                question: badge.lesson.question.example.text,
                choices: badge.choices,
                broughtBy: foods.first { $0.id == brought.food }
            )
        )
    }
}
