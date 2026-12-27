import Configuration
import PostgresNIO

/// The food words that `content/foods.json` doesn't know yet, with how often each came up.
///
///     swift run --package-path server App undecided
///
/// On the live site it runs in the App Platform console, as `./App undecided`. It is about everyone
/// together, so it names no user, and it shows nothing else of an entry.
func undecidedFoods(config: ConfigReader) async throws -> String {
    let words = try await withDatabase(from: config) { postgres, logger in
        // If Claude ever copies half an entry instead of a word, it doesn't end up here.
        try await postgres.query(
            """
            SELECT lower(words), count(*) FROM meal_foods WHERE food IS NULL AND char_length(words) <= 40
            GROUP BY 1 ORDER BY 2 DESC, 1
            """,
            logger: logger
        ).collect().map { try $0.decode((String, Int).self) }
    }
    guard !words.isEmpty else { return "content/foods.json knows every food so far." }
    return words.map { word, times in "\(times)\t\(word)" }.joined(separator: "\n")
}
