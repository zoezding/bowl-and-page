import BadgeRules
import EntryReader
import Foundation
import Logging
import PostgresNIO

typealias PickBadge = @Sendable (EntryFacts) async throws -> BroughtBadge?
typealias FindBadges = @Sendable (EntryFacts) async throws -> [BroughtBadge]

/// Lets Claude sort an entry, and saves what code makes of its answer.
///
/// The table `entries` is the queue, so nothing gets lost when Claude or this server is down. Whoever
/// works on an entry claims it first, so two servers never sort the same one. The whole way of an entry
/// is in `architecture/entry-flow.md`, and when we try again in `architecture/jobs.md`.
struct EntrySorter: Sendable {
    /// What came of an entry.
    enum Result: Equatable, Sendable {
        case saved
        /// It isn't for the diary, so it's deleted. The reading says why.
        case notSaved(EntryReading)
        /// Someone else is at it, or Claude doesn't answer. The loop tries again.
        case waits
    }

    var postgres: PostgresClient
    var reader: any EntryReader
    var budget: ClaudeBudget
    /// How often Claude reads something of one person in a day.
    var readings: DailyLimit
    var safety: SafetyMessages
    /// The badge an entry brings, decided by the rules in `policy/`.
    var pickBadge: PickBadge
    /// Every badge that fits an entry, by the same rules.
    var everyBadge: FindBadges
    var questions: QuestionPicker
    var hidden: HiddenBadges
    var logger: Logger
    /// Tests have a clock of their own.
    var now: @Sendable () -> Date = { .now }

    /// How long an entry belongs to whoever claimed it. Claude gets 30 seconds, and a second chance when
    /// its answer has the wrong shape. If the server stops in the middle, someone else goes on after this.
    static let claimSeconds: Double = 90
    static let secondsUntilGivingUp: Double = 24 * 60 * 60
    /// A new entry is left to its own request first, so that whoever wrote it gets the result.
    static let headStart: Double = 2
    static let foodBadgesADay = 3
    /// After the first try, the second and so on. Then every hour.
    static let waits: [Double] = [15, 60, 5 * 60, 30 * 60]

    /// Sorts one entry, unless someone is at it already. `mayDelete` is asked when Claude finds that the
    /// entry isn't for the diary. Without a yes, its words stay. `isAgain` is for the loop, when the first try
    /// didn't work: that isn't their doing, so it doesn't count as another reading.
    func processEntry(
        _ id: UUID, isAgain: Bool = false, mayDelete: @Sendable () -> Bool = { false }
    ) async -> Result {
        guard await !budget.isUsedUp(at: now()) else { return .waits }
        do {
            guard let entry = try await claim(id) else { return .waits }
            guard isAgain || readings.allows(entry.person.uuidString, at: now()) else {
                try await waitUntilTomorrow(entry.person)
                return .waits
            }
            do {
                var reading = try await ask(about: entry)
                reading.safety = safety.look(at: entry.words, after: reading.safety)
                // To a question of ours, "nope" is an answer.
                let isAnswer = entry.asked != nil && [.unrelated, .unreadable].contains(reading.situation)
                let isToDelete = !reading.isToKeep && !isAnswer && mayDelete()
                let isStillOurs = isToDelete ? try await delete(entry) : try await save(reading, for: entry)
                guard isStillOurs else { return .waits }
                logger.info("Sorted an entry", metadata: ["try": "\(entry.tries)"])
                return isToDelete ? .notSaved(reading) : .saved
            } catch {
                try await tryLater(entry, after: error)
                return .waits
            }
        } catch {
            // The database doesn't answer, or this server is stopping. The claim runs out by itself.
            if !Task.isCancelled {
                logger.error("Could not reach an entry", metadata: ["why": "\(nameForLog(error))"])
            }
            return .waits
        }
    }

    /// Every entry whose time has come, the oldest first and one after the other.
    func sortWhatIsDue() async {
        let now = now()
        guard await !budget.isUsedUp(at: now) else { return }
        do {
            // Whoever claims an entry first says when to give up on it.
            let due = try await postgres.query(
                """
                SELECT id, give_up_at IS NOT NULL FROM entries WHERE state = 'waiting' AND next_try_at <= \(now)
                  AND written_at <= \(now.addingTimeInterval(-Self.headStart))
                ORDER BY written_at LIMIT 100
                """,
                logger: logger
            ).collect().map { try $0.decode((UUID, Bool).self) }
            for (id, isAgain) in due where !Task.isCancelled {
                _ = await processEntry(id, isAgain: isAgain)
            }
        } catch where !Task.isCancelled {
            logger.error("Could not look for entries to sort", metadata: ["why": "\(nameForLog(error))"])
        } catch {}
    }

    // MARK: Steps

    private struct Claimed {
        var id: UUID
        var person: UUID
        var words: String
        /// They said so after we asked.
        var ateIt: Bool
        /// The meal our bot asked about, when this is the answer.
        var asked: AskedMeal?
        var writtenAt: Date
        var timeZone: TimeZone
        /// This one included. Whoever claims the entry next has a higher number.
        var tries: Int
        var giveUpAt: Date
    }

    /// Nil when it isn't waiting, or not yet. PostgreSQL lets only one of two servers through here.
    private func claim(_ id: UUID) async throws -> Claimed? {
        let now = now()
        let row = try await postgres.query(
            """
            UPDATE entries SET tries = tries + 1,
              next_try_at = \(now.addingTimeInterval(Self.claimSeconds)),
              give_up_at = coalesce(give_up_at, \(now.addingTimeInterval(Self.secondsUntilGivingUp)))
            WHERE id = \(id) AND state = 'waiting' AND next_try_at <= \(now)
            RETURNING user_id, coalesce(edited_words, words), ate_it, asked_meal, asked_time, asked_after, written_at,
              time_zone, tries, give_up_at
            """,
            logger: logger
        ).collect().first
        guard let row else { return nil }
        let (person, words, ateIt, meal, mealtime, eatenAt, writtenAt, zone, tries, giveUpAt) = try row.decode(
            (UUID, String, Bool, String?, Date?, Date?, Date, String, Int, Date).self
        )
        var asked: AskedMeal?
        if let meal = meal.flatMap(Mealtimes.Meal.init), let time = mealtime ?? eatenAt {
            asked = AskedMeal(meal, at: time, isAfter: eatenAt != nil)
        }
        return Claimed(
            id: id, person: person, words: words, ateIt: ateIt, asked: asked, writtenAt: writtenAt,
            timeZone: TimeZone(identifier: zone) ?? .gmt, tries: tries, giveUpAt: giveUpAt
        )
    }

    /// Claude has read all it reads of this person today. Everything of theirs that waits goes along, so it doesn't
    /// stand in front of what others wrote. Tomorrow, each of them starts over.
    private func waitUntilTomorrow(_ person: UUID) async throws {
        try await postgres.query(
            """
            UPDATE entries SET give_up_at = NULL,
              next_try_at = (\(day(of: now(), in: .gmt))::date + 1)::timestamp AT TIME ZONE 'UTC'
            WHERE user_id = \(person) AND state = 'waiting'
            """,
            logger: logger
        )
        logger.notice("Someone reached the readings of a day")
    }

    private func ask(about entry: Claimed) async throws -> EntryReading {
        var words = entry.asked?.question(with: entry.words) ?? entry.words
        if entry.ateIt { words += "\n\nI ate this." }
        do {
            return try await reader.read(words, spent: count)
        } catch ReadingError.wrongShape {
            return try await reader.read(words, spent: count)
        }
    }

    private func count(_ microdollars: Int) async {
        await budget.count(microdollars, at: now())
    }

    private func delete(_ entry: Claimed) async throws -> Bool {
        try await !postgres.query(
            """
            DELETE FROM entries WHERE id = \(entry.id) AND user_id = \(entry.person)
              AND state = 'waiting' AND tries = \(entry.tries)
            RETURNING 1
            """,
            logger: logger
        ).collect().isEmpty
    }

    /// All of it or nothing. When the entry is gone by now, or someone else has claimed it, this
    /// changes nothing and is false, like `delete`.
    private func save(_ reading: EntryReading, for entry: Claimed) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            // Only one entry of a person at a time, or two could bring the same badge. "NO KEY" still
            // lets another browser of theirs in, which may be waiting for the entry itself.
            let person = try await connection.query(
                """
                SELECT badges_stopped_at IS NOT NULL, \(unescaped: Mealtimes.columns)
                FROM users WHERE id = \(entry.person) FOR NO KEY UPDATE
                """,
                logger: logger
            ).collect().first
            guard let person else { return false }
            let (areBadgesStopped, breakfast, lunch, dinner) = try person.decode(
                (Bool, Int?, Int?, Int?).self
            )

            let stillOurs = try await connection.query(
                """
                UPDATE entries SET state = 'sorted', sorted_at = \(now()), in_english = \(reading.inEnglish),
                  safety = \(reading.safety.rawValue), prompt_version = \(reader.version), fits = NULL
                WHERE id = \(entry.id) AND user_id = \(entry.person)
                  AND state = 'waiting' AND tries = \(entry.tries)
                RETURNING badge, CASE WHEN asked_time IS NULL THEN chosen_at END, chosen_day::text,
                  NOT EXISTS (SELECT FROM entries AS other WHERE user_id = \(entry.person) AND id <> \(entry.id))
                """,
                logger: logger
            ).collect().first
            guard let stillOurs else { return false }
            let (badge, chosenAt, chosenDay, isFirst) = try stillOurs.decode((String?, Date?, String?, Bool).self)
            // They changed the words, so what the old ones said goes.
            for table in ["meals", "feelings", "claims", "health_notes"] {
                try await connection.query(
                    """
                    DELETE FROM \(unescaped: table) USING entries
                    WHERE entries.id = entry_id AND entry_id = \(entry.id) AND user_id = \(entry.person)
                    """,
                    logger: logger
                )
            }
            if reading.safety == .restricting {
                try await connection.query(
                    """
                    UPDATE users SET badges_stopped_at = coalesce(badges_stopped_at, \(now()))
                    WHERE id = \(entry.person)
                    """,
                    logger: logger
                )
            }
            // Then nothing but the words is kept.
            guard reading.situation == .log else { return true }

            let found = reading.checked(
                against: entry.words,
                writtenAt: entry.writtenAt,
                in: entry.timeZone,
                mealtimes: Mealtimes(breakfast: breakfast, lunch: lunch, dinner: dinner),
                answering: entry.asked,
                earlierMeals: try await mealsBefore(entry, on: connection)
            )
            try await save(found, for: entry, on: connection)
            // The time of a question by our bot isn't one that they chose.
            if let chosenAt, let chosenDay {
                try await connection.moveFirst(
                    of: entry.id, on: chosenDay, of: entry.person, to: chosenAt, on: chosenDay, logger: logger
                )
            }
            guard reading.safety == .allClear, !areBadgesStopped else { return true }

            let facts = try await facts(
                about: found, in: entry.id, of: entry.person, words: entry.words, isInEnglish: reading.inEnglish,
                on: connection
            )
            // When they changed the words, it may have brought one before.
            var brought = badge
            if brought == nil {
                brought = try await saveBadge(
                    for: found, of: entry, isInEnglish: reading.inEnglish, knowing: facts, on: connection)
            }
            try await saveFoodBadge(for: found, of: entry, on: connection)
            let fitting = try await everyBadge(facts)
            try await saveWhatFits(fitting, for: entry, on: connection)
            if isFirst {
                try await saveWhatIsLeft(of: fitting, for: entry, after: brought, knowing: facts, on: connection)
            }
            try await hidden.give(
                to: entry.person, for: entry.id, CopiedLabel(words: entry.words).hasIngredients ? .readTheLabel : nil,
                at: now(), in: entry.timeZone, on: connection, logger: logger)
            return true
        }
    }

    /// The badge this entry brings, in pencil, with the question about their own words if it has one.
    /// Never a badge that they have.
    private func saveBadge(
        for found: CheckedReading, of entry: Claimed, isInEnglish: Bool, knowing facts: EntryFacts,
        on connection: PostgresConnection
    ) async throws -> String? {
        guard let brought = try await pickBadge(facts) else { return nil }
        // Nobody can tap an English word in an entry that has none.
        let own =
            isInEnglish ? questions.own(for: brought.badge, broughtBy: brought.food, in: found, entry.words) : nil
        try await connection.query(
            """
            UPDATE entries SET badge = \(brought.badge), badge_food = \(brought.food), own_question = \(own)
            WHERE id = \(entry.id) AND user_id = \(entry.person)
            """,
            logger: logger
        )
        return brought.badge
    }

    /// The first food in the sentence that they never wrote before: one for each entry, and three for each day.
    private func saveFoodBadge(
        for found: CheckedReading, of entry: Claimed, on connection: PostgresConnection
    ) async throws {
        let foods = questions.table.badges(of: found.meals.flatMap(\.foods), in: entry.words)
        try await connection.query(
            """
            INSERT INTO user_badges (user_id, badge, kind, day, entry_id, coloured_at)
            SELECT user_id, food, 'food', day, id, \(now())
            FROM entries, unnest(\(foods)) WITH ORDINALITY AS written (food, place)
            WHERE id = \(entry.id) AND user_id = \(entry.person)
              AND food NOT IN (SELECT badge FROM user_badges WHERE user_id = \(entry.person))
              -- When they changed the words, it may have brought one before.
              AND NOT EXISTS (SELECT FROM user_badges WHERE entry_id = \(entry.id) AND kind = 'food')
              -- Of the day they wrote it, and not the one they ate it.
              AND \(Self.foodBadgesADay) > (
                SELECT count(*) FROM user_badges AS theirs
                WHERE user_id = \(entry.person) AND kind = 'food' AND theirs.day = entries.day
              )
            ORDER BY place LIMIT 1
            """,
            logger: logger
        )
    }

    /// The pages of the book that can name this entry in their margin.
    private func saveWhatFits(
        _ fitting: [BroughtBadge], for entry: Claimed, on connection: PostgresConnection
    ) async throws {
        let foods = Dictionary(fitting.map { ($0.badge, $0.food) }) { first, _ in first }
        try await connection.query(
            "UPDATE entries SET fits = \(WhatFits(foods: foods)) WHERE id = \(entry.id) AND user_id = \(entry.person)",
            logger: logger
        )
    }

    /// How many other badges this meal could bring. The page says it after the first entry of a diary.
    private func saveWhatIsLeft(
        of fitting: [BroughtBadge], for entry: Claimed, after badge: String?, knowing facts: EntryFacts,
        on connection: PostgresConnection
    ) async throws {
        let others = Set(fitting.map(\.badge)).subtracting(facts.coloured + [badge ?? ""])
        let left = facts.meals.isEmpty ? 0 : others.count
        try await connection.query(
            "UPDATE entries SET more_to_learn = \(left) WHERE id = \(entry.id) AND user_id = \(entry.person)",
            logger: logger
        )
    }

    private func save(
        _ found: CheckedReading, for entry: Claimed, on connection: PostgresConnection
    ) async throws {
        let zone = entry.timeZone.identifier
        func insert(_ query: PostgresQuery) async throws {
            try await connection.query(query, logger: logger)
        }

        var mealIDs: [UUID] = []
        for (index, meal) in found.meals.enumerated() {
            let id = UUID()
            mealIDs.append(id)
            try await insert(
                """
                INSERT INTO meals (id, entry_id, position, dish, dish_is_plural, eaten_at, time_zone, day)
                VALUES (\(id), \(entry.id), \(index + 1), \(meal.dish), \(meal.dishIsPlural), \(meal.eatenAt),
                  \(zone), \(day(of: meal.eatenAt, in: entry.timeZone))::date)
                """)
            for (index, food) in meal.foods.enumerated() {
                try await insert(
                    """
                    INSERT INTO meal_foods (meal_id, position, food, words, starts_at)
                    VALUES (\(id), \(index + 1), \(food.food), \(food.words), \(food.startsAt))
                    """)
            }
        }
        for (index, feeling) in found.feelings.enumerated() {
            let meal: UUID? =
                switch feeling.meal {
                case .inThisEntry(let place): mealIDs[place]
                case .earlier(let meal): meal.id
                case nil: nil
                }
            try await insert(
                """
                INSERT INTO feelings (entry_id, position, meal_id, kind, words, felt_at, time_zone, day)
                VALUES (\(entry.id), \(index + 1), \(meal), \(feeling.kind.rawValue), \(feeling.words),
                  \(feeling.feltAt), \(zone), \(day(of: feeling.feltAt, in: entry.timeZone))::date)
                """)
        }
        for (index, claim) in found.claims.enumerated() {
            try await insert(
                """
                INSERT INTO claims (entry_id, position, food, words, says_avoid, about_dieting)
                VALUES (\(entry.id), \(index + 1), \(claim.food), \(claim.words), \(claim.saysAvoid),
                  \(claim.aboutDieting))
                """)
        }
        for note in found.healthNotes {
            try await insert(
                "INSERT INTO health_notes (entry_id, kind) VALUES (\(entry.id), \(note.rawValue))")
        }
    }

    /// Their own meals that "so full" can be about. It may be about yesterday, so this goes back far enough.
    private func mealsBefore(
        _ entry: Claimed, on connection: PostgresConnection
    ) async throws -> [EarlierMeal] {
        let threeDays: Double = 3 * 24 * 60 * 60
        return try await connection.query(
            """
            SELECT meals.id, eaten_at FROM meals JOIN entries ON entries.id = entry_id
            WHERE user_id = \(entry.person) AND written_at < \(entry.writtenAt)
              AND eaten_at > \(entry.writtenAt.addingTimeInterval(-threeDays))
            """,
            logger: logger
        ).collect().map { row in
            let (id, eatenAt) = try row.decode((UUID, Date).self)
            return EarlierMeal(id: id, eatenAt: eatenAt)
        }
    }

    /// After 24 hours it stops, and the words stay. While only we can change something, such as
    /// when the money for the month is used up, those hours stand still.
    private func tryLater(_ entry: Claimed, after error: any Error) async throws {
        let now = now()
        let wait = entry.tries <= Self.waits.count ? Self.waits[entry.tries - 1] : 60 * 60
        let isOurs = (error as? ReadingError)?.isOursToFix ?? false
        let giveUpAt = isOurs ? entry.giveUpAt.addingTimeInterval(wait) : entry.giveUpAt
        let isOver = now >= giveUpAt
        try await postgres.query(
            """
            UPDATE entries SET state = \(isOver ? "given_up" : "waiting"),
              next_try_at = \(now.addingTimeInterval(wait)), give_up_at = \(giveUpAt)
            WHERE id = \(entry.id) AND user_id = \(entry.person)
              AND state = 'waiting' AND tries = \(entry.tries)
            """,
            logger: logger
        )
        // An error reaches Zoe. The first minute isn't worth one, because Claude is often back by then.
        let isNews = isOver || isOurs || entry.tries > 2
        logger.log(
            level: isNews ? .error : .warning,
            isOver ? "Gave up on sorting an entry" : "Could not sort an entry",
            metadata: ["why": "\(nameForLog(error))", "try": "\(entry.tries)"]
        )
    }
}

extension PostgresConnection {
    /// Gives a new time to the first thing an entry says about this day, or to the first of all when it
    /// says nothing about this day. Whatever was at the same moment goes along, such as "felt great".
    func moveFirst(
        of entry: UUID, on day: String, of person: UUID, to moment: Date, on newDay: String, logger: Logger
    ) async throws {
        try await query(
            """
            WITH first AS (
              SELECT moment FROM (
                SELECT eaten_at AS moment, meals.day FROM meals JOIN entries ON entries.id = entry_id
                WHERE entry_id = \(entry) AND user_id = \(person)
                UNION ALL
                SELECT felt_at, feelings.day FROM feelings JOIN entries ON entries.id = entry_id
                WHERE entry_id = \(entry) AND user_id = \(person)
              ) AS found ORDER BY day = \(day)::date DESC, moment LIMIT 1
            ), eaten AS (
              UPDATE meals SET eaten_at = \(moment), day = \(newDay)::date
              FROM first WHERE entry_id = \(entry) AND eaten_at = first.moment
            )
            UPDATE feelings SET felt_at = \(moment), day = \(newDay)::date
            FROM first WHERE entry_id = \(entry) AND felt_at = first.moment
            """,
            logger: logger
        )
    }
}

/// Waits for some work, but not longer than `limit`. Then this is nil, and the work goes on by itself.
func answer<Value: Sendable>(within limit: Duration, from work: Task<Value, Never>) async -> Value? {
    let (answers, answer) = AsyncStream.makeStream(of: Value.self)
    Task { answer.yield(await work.value) }
    return await withTaskGroup(of: Value?.self) { group in
        group.addTask { await answers.first { _ in true } }
        group.addTask {
            try? await Task.sleep(for: limit)
            return nil
        }
        defer { group.cancelAll() }
        return await group.next() ?? nil
    }
}
