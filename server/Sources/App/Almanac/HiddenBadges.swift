import EntryReader
import Foundation
import Logging
import PostgresNIO

/// The badges nobody tells them about. What each one is for is in `product/badges.md`.
///
/// This looks at everything someone did so far, and not only at the last thing. So each rule is one sentence here,
/// and it doesn't matter which part of the site they were in when it came true.
struct HiddenBadges: Sendable {
    /// What nobody can tell from the tables a moment later.
    enum JustNow: String {
        case readTheLabel = "read-the-label"
        case secondLook = "second-look"
        case aWeekInWords = "a-week-in-words"
        case headlineHunter = "headline-hunter"
    }

    /// Every page of the book, and the chapter of each.
    private let pages: [String]
    private let chapters: [Int]

    init(book: Book) {
        pages = book.chapters.flatMap(\.sections)
        chapters = book.chapters.flatMap { chapter in chapter.sections.map { _ in chapter.number } }
    }

    /// Gives them those they earned and don't have yet. None while badges are stopped.
    ///
    /// - Parameter entry: the one that was just sorted or changed. Today can show the badge beside it.
    func give(
        to person: UUID, for entry: UUID? = nil, _ justNow: JustNow? = nil, at now: Date, in timeZone: TimeZone,
        on connection: PostgresConnection, logger: Logger
    ) async throws {
        try await connection.query(
            """
            WITH theirs AS (
              -- Until we have read what they wrote, it may be serious.
              SELECT * FROM entries
              WHERE user_id = \(person) AND state = 'sorted' AND safety = \(EntryReading.Safety.allClear.rawValue)
            ), pages AS (
              SELECT * FROM unnest(\(pages), \(chapters)) AS pages (badge, chapter)
            ), coloured AS (
              SELECT badge FROM user_badges WHERE user_id = \(person) AND kind = 'knowledge'
            ), dishes AS (
              -- What each dish brought. With two meals in an entry, it's the one with the food that did.
              SELECT DISTINCT dish, theirs.badge FROM theirs JOIN meals ON entry_id = theirs.id
              WHERE dish <> '' AND theirs.badge IS NOT NULL AND (
                badge_food IS NULL OR EXISTS (SELECT FROM meal_foods WHERE meal_id = meals.id AND food = badge_food)
              )
            ), tries AS (
              SELECT is_right, count(*) OVER so_far AS number, count(*) FILTER (WHERE is_right) OVER so_far AS right_ones
              FROM answers WHERE user_id = \(person) AND choice IS NOT NULL
              WINDOW so_far AS (PARTITION BY badge ORDER BY answered_at, id)
            ), earned (badge) AS (
              SELECT 'first-line' WHERE EXISTS (SELECT FROM theirs)
              UNION ALL
              SELECT 'how-it-felt' WHERE EXISTS (SELECT FROM feelings JOIN theirs ON theirs.id = entry_id)
              UNION ALL
              SELECT 'same-again' WHERE EXISTS (
                SELECT FROM dishes JOIN coloured USING (badge) GROUP BY dish HAVING count(*) >= 5
              )
              UNION ALL
              SELECT 'one-bowl-six-pages' WHERE EXISTS (
                SELECT FROM dishes JOIN pages USING (badge) GROUP BY dish HAVING count(DISTINCT chapter) = 6
              )
              UNION ALL
              SELECT 'time-traveller' WHERE EXISTS (
                SELECT FROM meals JOIN theirs ON theirs.id = entry_id WHERE meals.day = theirs.day - 1
              )
              UNION ALL
              -- Adding what was in "Lunch" puts nothing right.
              SELECT 'fixed-it' WHERE EXISTS (
                SELECT FROM theirs
                -- An answer to our bot has the time of the question there, and nobody chose that.
                WHERE chosen_at IS NOT NULL AND asked_time IS NULL
                  OR NOT starts_with(lower(edited_words), lower(words))
              )
              UNION ALL
              SELECT 'third-time-lucky' WHERE EXISTS (
                SELECT FROM tries WHERE is_right AND number = 3 AND right_ones = 1
              )
              UNION ALL
              SELECT 'not-today' WHERE EXISTS (SELECT FROM answers WHERE user_id = \(person) AND choice IS NULL)
              UNION ALL
              -- A list of foods has no dish.
              SELECT 'took-it-apart' WHERE EXISTS (
                SELECT FROM theirs JOIN meals ON entry_id = theirs.id JOIN meal_foods ON meal_id = meals.id
                WHERE dish <> ''
                GROUP BY meals.id HAVING count(DISTINCT coalesce(food, lower(meal_foods.words))) >= 5
              )
              UNION ALL
              SELECT 'hello-bot' WHERE EXISTS (SELECT FROM theirs WHERE from_telegram)
              UNION ALL
              SELECT 'welcome-back' WHERE EXISTS (
                SELECT FROM theirs JOIN (
                  SELECT id, written_at - lag(written_at) OVER (ORDER BY written_at) AS away
                  FROM entries WHERE user_id = \(person)
                ) AS all_of_them USING (id) WHERE away > interval '7 days'
              )
              UNION ALL
              SELECT 'page-turned' WHERE EXISTS (
                SELECT FROM pages LEFT JOIN coloured USING (badge)
                GROUP BY chapter HAVING count(*) = count(coloured.badge)
              )
              UNION ALL
              SELECT 'the-last-page' WHERE NOT EXISTS (
                SELECT FROM pages WHERE badge NOT IN (SELECT badge FROM coloured)
              )
              UNION ALL
              SELECT \(justNow?.rawValue)::text
            )
            INSERT INTO user_badges (user_id, badge, kind, day, entry_id, coloured_at)
            SELECT users.id, badge, 'hidden', \(day(of: now, in: timeZone))::date, \(entry), \(now)
            FROM earned JOIN users ON users.id = \(person)
            WHERE badge IS NOT NULL AND badges_stopped_at IS NULL
            ON CONFLICT (user_id, badge) DO NOTHING
            """,
            logger: logger
        )
    }
}
