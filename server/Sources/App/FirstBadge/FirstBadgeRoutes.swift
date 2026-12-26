import Hummingbird

/// Where the first badge sends a meal, only there with `FIRST_BADGE=true`. It saves nothing
/// and logs nothing that someone wrote. `openapi.yaml` describes it. The question is
/// answered at `/api/answers`, like every question of the book.
func addFirstBadgeRoutes(to router: Router<AppRequestContext>, content: FirstBadgeContent) {
    router.post("/api/entries") { request, context -> EntryReply in
        let entry = try await request.decode(as: NewEntry.self, context: context)
        guard entry.words.utf16.count <= NewEntry.longest else {
            throw HTTPError(.unprocessableContent, message: "too_long")
        }
        return content.reply(to: entry)
    }
}

struct NewEntry: Decodable {
    static let longest = 500

    var words: String
    /// The badges this browser already has.
    var found: [String]
}

struct EntryReply: ResponseEncodable {
    /// The fixed reply to an emergency. When it is there, nothing else is.
    var emergency: String?
    var foods: [FoundFood] = []
    var badge: FoundBadge?
}

struct FoundFood: Codable {
    var id: String
    /// Where its name is in the words, counted in UTF-16.
    var start: Int
    var length: Int
}

struct FoundBadge: Codable {
    var id: String
    var name: String
    var summary: String
    var question: String
    var choices: [String]
    /// The food that brought it. Missing when the whole meal did.
    var broughtBy: FoundFood?
}

extension FirstBadgeContent {
    func reply(to entry: NewEntry) -> EntryReply {
        // Before anything else.
        if emergency.isIn(entry.words) {
            return EntryReply(emergency: emergency.reply)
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
