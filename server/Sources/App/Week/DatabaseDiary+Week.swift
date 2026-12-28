import EntryReader
import Foundation
import PostgresNIO

/// A week of a diary, read fresh each time.
extension DatabaseDiary {
    func week(with date: String?, in browser: SessionToken, at now: Date) async throws -> Week? {
        try await postgres.withTransaction(logger: logger) { connection -> Week? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            return try await week(with: date, of: person, at: now, on: connection)
        }
    }

    func latestWeek(in chat: Int64, at now: Date) async throws -> Week? {
        try await postgres.withTransaction(logger: logger) { connection -> Week? in
            guard let person = try await findPerson(in: chat, on: connection) else { return nil }
            return try await week(with: nil, of: person, at: now, on: connection)
        }
    }

    private func week(
        with date: String?, of person: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> Week? {
        let today = day(of: now, in: person.timeZone)
        guard let running = daysOfWeek(with: today) else { return nil }
        let written = try await connection.query(
            """
            WITH theirs AS (SELECT * FROM entries WHERE user_id = \(person.id)), \(unescaped: Self.standing)
            SELECT DISTINCT day::text FROM standing WHERE day < \(running[0])::date
            """,
            logger: logger
        ).collect().map { try $0.decode(String.self) }
        let weeks = Set(written.compactMap { daysOfWeek(with: $0)?[0] }).sorted(by: >)

        guard let dates = daysOfWeek(with: date ?? weeks.first ?? today),
            dates == running || weeks.contains(dates[0])
        else { return nil }
        let last = try await lastWeek(of: person, at: now, on: connection)
        var week = try await week(dates, of: person, on: connection)
        week.isOver = dates != running
        week.weeks = weeks
        week.isInToday = dates[0] == last.monday ? last.isInToday : nil
        return week
    }

    /// One that is over, with all seven days.
    private func week(_ dates: [String], of person: Person, on connection: PostgresConnection) async throws -> Week {
        let summary = try await connection.query(
            "SELECT words FROM weekly_summaries WHERE user_id = \(person.id) AND monday = \(dates[0])::date",
            logger: logger
        ).collect().first
        return Week(
            days: try await days(dates, of: person, on: connection),
            isOver: true, areBadgesStopped: person.areBadgesStopped,
            healthNotes: try await healthNotes(of: person, on: connection),
            summary: try summary?.decode(String?.self) ?? nil
        )
    }

    /// Last week, for the job on Monday morning.
    func lastWeek(of person: Person, at now: Date) async throws -> Week? {
        try await postgres.withTransaction(logger: logger) { connection -> Week? in
            let monday = try await lastWeek(of: person, at: now, on: connection).monday
            guard let dates = daysOfWeek(with: monday) else { return nil }
            return try await week(dates, of: person, on: connection)
        }
    }

    /// Everyone with an account who wrote something lately, for the same job. It only learns who they are, so this
    /// names no user.
    func whoWrote(since moment: Date) async throws -> [Person] {
        try await postgres.withTransaction(logger: logger) { connection -> [Person] in
            try await people(
                """
                SELECT id, invite_id, time_zone, expires_at, badges_stopped_at IS NOT NULL,
                  adult_at IS NOT NULL AND ai_consent_at IS NOT NULL
                FROM users
                WHERE expires_at IS NULL AND badges_stopped_at IS NULL
                  AND EXISTS (SELECT FROM entries WHERE user_id = users.id AND written_at >= \(moment))
                ORDER BY created_at
                """,
                on: connection
            )
        }
    }

    /// The Monday of last week, and whether they keep its question in Today. So the question goes by itself when
    /// their Sunday is over.
    func lastWeek(
        of person: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> (monday: String, isInToday: Bool) {
        try await connection.query(
            """
            SELECT monday::text, coalesce(question_kept_from = monday, false)
            FROM users, (
              SELECT date_trunc('week', \(day(of: now, in: person.timeZone))::date::timestamp)::date - 7 AS monday
            ) AS last_week
            WHERE id = \(person.id)
            """,
            logger: logger
        ).collect()[0].decode((String, Bool).self)
    }

    func keepQuestion(from monday: String?, in browser: SessionToken, at now: Date) async throws {
        try await postgres.withTransaction(logger: logger) { connection in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else { return }
            try await connection.query(
                "UPDATE users SET question_kept_from = \(monday)::date WHERE id = \(person.id)", logger: logger)
        }
    }

    func give(_ badge: HiddenBadges.JustNow, to browser: SessionToken, at now: Date) async throws {
        try await postgres.withTransaction(logger: logger) { connection in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else { return }
            try await hidden.give(
                to: person.id, badge, at: now, in: person.timeZone, on: connection, logger: logger)
        }
    }

    /// An entry stands on the same days as in `days`.
    private static let standing = """
        standing AS (
          SELECT theirs.id, coalesce(found.day, chosen_day, theirs.day) AS day,
            coalesce(min(moment), chosen_at, written_at) AS moment
          FROM theirs LEFT JOIN (
            SELECT entry_id, meals.day, eaten_at AS moment FROM meals JOIN theirs ON theirs.id = entry_id
            UNION ALL
            SELECT entry_id, feelings.day, felt_at FROM feelings JOIN theirs ON theirs.id = entry_id
          ) AS found ON entry_id = theirs.id
          GROUP BY theirs.id, found.day, chosen_day, theirs.day, chosen_at, written_at
        )
        """

    /// An entry on one of the days it is about.
    private struct Place: Hashable {
        var entry: UUID
        var day: String
    }

    private func days(
        _ dates: [String], of person: Person, on connection: PostgresConnection
    ) async throws -> [Week.Day] {
        let hard: [EntryReading.Safety] = [.emergency, .notWantingToLive, .restricting]
        let rows = try await connection.query(
            """
            WITH theirs AS (SELECT * FROM entries WHERE user_id = \(person.id)),
              \(unescaped: Self.standing), \(unescaped: Self.quotable)
            SELECT theirs.id, standing.day::text, coalesce(edited_words, words), moment, time_zone,
              state = 'sorted' AND coalesce(safety <> ALL (\(hard.map(\.rawValue))), true),
              theirs.id IN (SELECT id FROM quotable)
            FROM standing JOIN theirs ON theirs.id = standing.id
            WHERE standing.day BETWEEN \(dates[0])::date AND \(dates[6])::date
            ORDER BY moment, written_at
            """,
            logger: logger
        ).collect().map { try $0.decode((UUID, String, String, Date, String, Bool, Bool).self) }

        // In a hard time, only their words.
        let isCalm = !person.areBadgesStopped
        let meals = isCalm ? try await meals(on: dates, of: person, on: connection) : [:]
        let feelings = isCalm ? try await feelings(on: dates, of: person, on: connection) : [:]
        let badges = isCalm ? try await colouredIn(on: dates, by: person, on: connection) : [:]
        return dates.map { date in
            Week.Day(
                date: date, badges: badges[date] ?? [],
                entries: rows.filter { $0.1 == date }.map { id, _, words, moment, zone, canBeCounted, canBeQuoted in
                    let place = Place(entry: id, day: date)
                    return Week.Entry(
                        words: words, time: time(of: moment, in: TimeZone(identifier: zone) ?? .gmt),
                        canBeCounted: canBeCounted, canBeQuoted: canBeQuoted,
                        meals: meals[place] ?? [], feelings: feelings[place] ?? [])
                })
        }
    }

    private func meals(
        on dates: [String], of person: Person, on connection: PostgresConnection
    ) async throws -> [Place: [Week.Meal]] {
        let rows = try await connection.query(
            """
            SELECT entry_id, meals.day::text, dish, eaten_at, meals.time_zone,
              ARRAY(
                SELECT food FROM meal_foods WHERE meal_id = meals.id AND food IS NOT NULL ORDER BY position
              ),
              ARRAY(
                SELECT CASE WHEN starts_at IS NULL THEN '' ELSE words END
                FROM meal_foods WHERE meal_id = meals.id AND food IS NOT NULL ORDER BY position
              ),
              EXISTS (
                SELECT FROM feelings
                WHERE meal_id = meals.id AND kind = \(EntryReading.Feeling.Kind.full.rawValue)
                  AND felt_at >= eaten_at + interval '2 hours'
              )
            FROM meals JOIN entries ON entries.id = entry_id
            WHERE user_id = \(person.id) AND meals.day BETWEEN \(dates[0])::date AND \(dates[6])::date
            ORDER BY eaten_at, meals.position
            """,
            logger: logger
        ).collect()
        var meals: [Place: [Week.Meal]] = [:]
        for row in rows {
            let (entry, date, dish, moment, zone, foods, words, keptThemFull) = try row.decode(
                (UUID, String, String, Date, String, [String], [String], Bool).self)
            meals[Place(entry: entry, day: date), default: []].append(
                Week.Meal(
                    dish: dish, time: time(of: moment, in: TimeZone(identifier: zone) ?? .gmt),
                    foods: zip(foods, words).map { .init(id: $0, words: $1) }, keptThemFull: keptThemFull))
        }
        return meals
    }

    private func feelings(
        on dates: [String], of person: Person, on connection: PostgresConnection
    ) async throws -> [Place: [Week.Feeling]] {
        let rows = try await connection.query(
            """
            SELECT feelings.entry_id, feelings.day::text, feelings.words, felt_at, feelings.time_zone, dish, (
              SELECT words FROM meal_foods WHERE meal_id = meals.id AND starts_at IS NOT NULL ORDER BY position LIMIT 1
            )
            FROM feelings JOIN entries ON entries.id = feelings.entry_id LEFT JOIN meals ON meals.id = meal_id
            WHERE user_id = \(person.id) AND feelings.words <> ''
              AND feelings.day BETWEEN \(dates[0])::date AND \(dates[6])::date
            ORDER BY felt_at, feelings.position
            """,
            logger: logger
        ).collect()
        var feelings: [Place: [Week.Feeling]] = [:]
        for row in rows {
            let (entry, date, words, moment, zone, dish, food) = try row.decode(
                (UUID, String, String, Date, String, String?, String?).self)
            feelings[Place(entry: entry, day: date), default: []].append(
                Week.Feeling(
                    words: words, time: time(of: moment, in: TimeZone(identifier: zone) ?? .gmt),
                    meal: dish.map { .init(dish: $0, food: food ?? "") }))
        }
        return feelings
    }

    private func colouredIn(
        on dates: [String], by person: Person, on connection: PostgresConnection
    ) async throws -> [String: [String]] {
        let rows = try await connection.query(
            """
            SELECT day::text, badge FROM user_badges
            WHERE user_id = \(person.id) AND kind = 'knowledge'
              AND day BETWEEN \(dates[0])::date AND \(dates[6])::date
            ORDER BY coloured_at, badge
            """,
            logger: logger
        ).collect().map { try $0.decode((String, String).self) }
        return Dictionary(grouping: rows, by: \.0).mapValues { $0.map(\.1) }
    }
}
