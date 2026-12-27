import BadgeRules
import EntryReader
import Foundation
import PostgresNIO

extension EntrySorter {
    /// What the badge rules ask about an entry. It is saved by now, at the time they chose.
    func facts(
        about found: CheckedReading, in entry: UUID, of person: UUID, words: String, isInEnglish: Bool,
        on connection: PostgresConnection
    ) async throws -> EntryFacts {
        let brought = try await connection.query(
            "SELECT DISTINCT badge FROM entries WHERE user_id = \(person) AND badge IS NOT NULL",
            logger: logger
        ).collect().map { try $0.decode(String.self) }
        let coloured = try await connection.query(
            "SELECT badge FROM user_badges WHERE user_id = \(person) AND kind = 'knowledge'", logger: logger
        ).collect().map { try $0.decode(String.self) }
        let sameDay = try await connection.query(
            """
            SELECT DISTINCT food
            FROM entries JOIN meals ON entry_id = entries.id JOIN meal_foods ON meal_id = meals.id
            WHERE user_id = \(person) AND entries.id <> \(entry) AND food IS NOT NULL AND meals.day IN (
              SELECT meals.day FROM entries JOIN meals ON entry_id = entries.id
              WHERE user_id = \(person) AND entries.id = \(entry)
            )
            """,
            logger: logger
        ).collect().map { try $0.decode(String.self) }
        return EntryFacts(
            meals: found.meals.map { $0.foods.map(\.food) },
            kept: EntryFacts.kept(in: found, words),
            sameDay: sameDay,
            feelings: try await feelings(in: entry, of: person, words: words, isInEnglish: isInEnglish, on: connection),
            claims: found.claims.map { .init(hasPercentage: hasPercentage($0.words)) },
            wrote: EntryFacts.wrote(in: words),
            cameUp: brought + coloured,
            coloured: coloured
        )
    }

    private func feelings(
        in entry: UUID, of person: UUID, words: String, isInEnglish: Bool, on connection: PostgresConnection
    ) async throws -> [EntryFacts.Feeling] {
        // "Went for a walk after dinner" says it, even when that dinner isn't in the diary.
        let isAfterAMeal = words.contains(
            /\bafter (\w+ ){0,2}(breakfast|brunch|lunch|dinner|supper|eating|meal)\b/.ignoresCase())
        return try await connection.query(
            """
            SELECT kind, feelings.words, (
              -- A meal in this entry only when the feeling belongs to it. It may have come later.
              SELECT (extract(epoch FROM felt_at - max(eaten_at)) / 60)::int
              FROM entries AS theirs JOIN meals ON meals.entry_id = theirs.id
              WHERE theirs.user_id = \(person) AND eaten_at <= felt_at
                AND (theirs.id <> \(entry) OR meals.id = feelings.meal_id)
            )
            FROM entries JOIN feelings ON feelings.entry_id = entries.id
            WHERE user_id = \(person) AND entries.id = \(entry) ORDER BY position
            """,
            logger: logger
        ).collect().map { row in
            let (kind, words, minutes) = try row.decode((String, String, Int?).self)
            // In another language, we can't tell a walk from training.
            let isLight = !isInEnglish || words.contains(/walk|stroll|stairs|dishes|clean|garden|stretch/.ignoresCase())
            return .init(kind: kind, isLight: isLight, minutesAfterAMeal: isAfterAMeal ? 0 : minutes)
        }
    }

    /// Such as "50% more" or "20 percent". 2% milk is only the name of a food.
    private func hasPercentage(_ claim: String) -> Bool {
        claim.contains(
            /(?:%|\bper ?cent\b)(?! (?:milk|juice|yogurt|cream|chocolate|cocoa|whole)\b)/.ignoresCase())
    }
}

/// The list of badges also looks for a few words that aren't foods. Code finds them, but only in English.
extension EntryFacts {
    static func wrote(in words: String) -> Set<Word> {
        Set(Word.allCases.filter { words.contains($0.pattern.ignoresCase()) })
    }

    /// The word belongs to the name, or stands before it: "canned tuna", "frozen green peas", "a can of beans".
    static func kept(in found: CheckedReading, _ words: String) -> [String: Kept] {
        var kept: [String: Kept] = [:]
        for food in found.meals.flatMap(\.foods) {
            guard let id = food.food, kept[id] == nil else { continue }
            let start = food.startsAt.map { String.Index(utf16Offset: $0, in: words) } ?? words.startIndex
            let before = words[..<start].firstMatch(
                of: /\b(frozen|canned|tinned|dried|cans? of|tins? of)(?: \w+)? $/.ignoresCase())
            let inside = food.words.firstMatch(of: /\b(frozen|canned|tinned|dried)\b/.ignoresCase())
            guard let word = before?.output.1 ?? inside?.output.1 else { continue }
            kept[id] = Kept(rawValue: word.lowercased()) ?? .canned
        }
        return kept
    }
}

extension EntryFacts.Word {
    fileprivate var pattern: Regex<Substring> {
        switch self {
        // Only with a list after it. "Granola bar: oats, sugars (honey, cane sugar), almonds" is one too, because
        // nobody writes sugars like that about anything but a package.
        case .ingredients: /\bingredients\b[^.!?]*,[^.!?]*,|:[^.!?]*,[^.!?]*\bsugars?\s*\([^.!?]*\)/
        // Or a big pot of something. Tea doesn't go into the fridge.
        case .leftovers:
            /\bleft[ -]?overs?\b|\b(?:(?:big|large|huge)|(?:made|cooked|making|cooking) a) (?:pot|batch)\b(?! of (?:tea|coffee))/
        case .multigrain: /\bmulti[ -]?grain\b/
        case .noAddedSugar: /\bno added sugars?\b|\bno sugars? added\b/
        case .superfood: /\bsuper[ -]?foods?\b/
        case .wholeWheat: /\bwhole[ -]?wheat\b/
        }
    }
}
