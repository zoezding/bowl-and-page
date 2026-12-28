import EntryReader

/// What someone wrote from a Monday to a Sunday.
struct Week: Equatable, Sendable {
    /// All seven, Monday first, also those without an entry.
    var days: [Day]
    /// Sunday is over, where they are.
    var isOver: Bool
    /// The Mondays of all weeks that are over and have an entry, the latest first.
    var weeks: [String] = []
    /// Since they wrote about barely eating. Then the days have nothing but words.
    var areBadgesStopped = false
    /// Everything they mentioned in any entry they still have.
    var healthNotes: Set<EntryReading.HealthNote> = []
    /// They keep its question in Today. Nil unless it is last week, because the question is about the week after.
    var isInToday: Bool?
    /// Claude's text about it, if there is one. It can be older than what they changed since, so nobody shows it
    /// without a look at the facts.
    var summary: String?

    struct Day: Equatable, Sendable {
        /// Such as "2026-12-24".
        var date: String
        /// The knowledge badges they coloured in.
        var badges: [String] = []
        /// From morning to evening. One about two days is on both.
        var entries: [Entry] = []
    }

    struct Entry: Equatable, Sendable {
        var words: String
        /// The first of what it says about this day, on the clock where they were, such as "9:05". Without a meal
        /// or a feeling, it's when they wrote it.
        var time: String
        /// We know what it says, and it isn't an emergency, not wanting to live, or barely eating.
        var canBeCounted = true
        /// By the rules in `product/food-almanac.md`.
        var canBeQuoted = true
        /// Of this day.
        var meals: [Meal] = []
        /// Of this day.
        var feelings: [Feeling] = []
    }

    struct Meal: Equatable, Sendable {
        /// What they called it. Empty when they only listed foods.
        var dish: String
        /// On the clock where they were, such as "9:05".
        var time: String
        /// Without those that are still undecided.
        var foods: [Food]
        /// They were full two hours later or more.
        var keptThemFull = false

        /// Before 11, but not a snack in the night.
        var isBreakfast: Bool {
            (4..<11).contains(Int(time.prefix { $0 != ":" }) ?? 0)
        }
    }

    struct Food: Equatable, Sendable {
        /// From `content/foods.json`.
        var id: String
        /// Theirs. Empty when they aren't in the entry.
        var words: String
    }

    struct Feeling: Equatable, Sendable {
        var words: String
        /// On the clock where they were, such as "9:05".
        var time: String
        /// The meal it followed.
        var meal: Name?
    }

    /// What someone called a meal.
    struct Name: Equatable, Sendable {
        /// Empty when they only listed foods.
        var dish: String
        /// Their word for one of its foods.
        var food: String
    }
}
