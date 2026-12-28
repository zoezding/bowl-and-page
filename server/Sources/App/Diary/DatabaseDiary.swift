import EntryReader
import Foundation
import Logging
import PostgresNIO

/// The diary in PostgreSQL.
///
/// Someone on trial is a user who expires after seven days. Whoever signs in no longer expires. Friends who open
/// the same link share its three entries, and only see the ones from their own browser. Once the site is open,
/// nobody needs a link, and every browser has three of its own.
struct DatabaseDiary: Diary {
    var postgres: PostgresClient
    var logger: Logger
    var table: FoodTable
    var hidden: HiddenBadges
    /// How many entries a trial has. Three on the live site.
    var trialEntries: Int
    /// Whether everyone gets in. Then an invite only brings the name tag.
    var isOpen = false

    private static let trialSeconds: Double = 7 * 24 * 60 * 60
    /// As many as the page of a food shows.
    private static let daysOfAFood = 4

    func owner(in browser: SessionToken, at now: Date) async throws -> DiaryOwner? {
        try await postgres.withTransaction(logger: logger) { connection -> DiaryOwner? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.hasDiary
            else { return nil }
            let later = now.addingTimeInterval(SessionToken.secondsWithoutAVisit)
            let suggestsTelegram = try await connection.query(
                """
                UPDATE sessions SET expires_at = \(later) FROM users
                WHERE token_hash = \(browser.hash) AND users.id = user_id
                RETURNING telegram_line_closed_at IS NULL
                """,
                logger: logger
            ).collect().first?.decode(Bool.self)
            guard !person.isMember else {
                return .member(
                    hasTicked: person.hasTicked, invite: try await invite(of: person, on: connection),
                    suggestsTelegram: suggestsTelegram ?? false
                )
            }
            var left = 0
            if isOpen {
                left = try await self.left(for: person, on: connection)
            } else if let invite = person.invite, try await !isTaken(invite, on: connection) {
                left = try await self.left(with: invite, at: now, on: connection)
            }
            return person.trial(left: left).map(DiaryOwner.onTrial)
        }
    }

    func signIn(
        _ account: GoogleAccount, in browser: SessionToken?, with code: InviteCode?, at now: Date
    ) async throws -> SignedIn {
        try await postgres.withTransaction(logger: logger) { connection -> SignedIn in
            var known: Person?
            if let browser { known = try await findPerson(in: browser, at: now, on: connection) }
            let onTrial = known.flatMap { $0.isMember ? nil : $0 }
            // The second of two at the same moment waits here, and then finds what the first one made.
            var invite = try await lockInvite(onTrial?.invite, or: code, on: connection)
            if isOpen { try await wait(for: account.id, on: connection) }

            let member: Person
            var entries = 0
            if let before = try await findMember(account, on: connection) {
                member = before
                if let onTrial { entries = try await move(onTrial, into: member, at: now, on: connection) }
            } else {
                let isTaken = try await isTaken(invite, on: connection)
                if isOpen {
                    // They get in without the name tag, which is somebody else's.
                    if isTaken { invite = nil }
                } else {
                    guard invite != nil else { return .noInvite }
                    guard !isTaken else { return .seatTaken }
                }
                if let onTrial, let kept = try await keep(onTrial, for: account, with: invite, on: connection) {
                    member = onTrial
                    entries = kept
                } else {
                    member = try await addMember(account, with: invite, at: now, on: connection)
                }
            }
            // A new key, so whoever knew the old one doesn't get in.
            if let browser {
                try await connection.query(
                    "DELETE FROM sessions WHERE token_hash = \(browser.hash)", logger: logger
                )
            }
            return .signedIn(try await openDiary(of: member, at: now, on: connection), entries: entries)
        }
    }

    func signOut(_ browser: SessionToken) async throws -> Bool {
        try await !postgres.query(
            """
            DELETE FROM sessions USING users
            WHERE token_hash = \(browser.hash) AND users.id = user_id AND google_id IS NOT NULL
            RETURNING 1
            """,
            logger: logger
        ).collect().isEmpty
    }

    func left(with invite: InviteCode?, at now: Date) async throws -> Int {
        guard !isOpen else { return trialEntries }
        guard let invite else { return 0 }
        return try await postgres.withTransaction(logger: logger) { connection -> Int in
            let found = try await connection.query(
                "SELECT id FROM invites WHERE code_hash = \(invite.hash)", logger: logger
            ).collect().first?.decode(UUID.self)
            guard let found else { return 0 }
            return try await left(with: found, at: now, on: connection)
        }
    }

    func save(_ writing: Writing, at now: Date) async throws -> Saved {
        do {
            return try await postgres.withTransaction(logger: logger) { connection -> Saved in
                try await save(writing, at: now, on: connection)
            }
        } catch let error as PostgresTransactionError
            where (error.closureError as? PSQLError)?.serverInfo?[.constraintName] == "entries_pkey"
        {
            return .idIsTaken
        }
    }

    private func save(
        _ writing: Writing, at now: Date, on connection: PostgresConnection
    ) async throws -> Saved {
        var known: Person?
        if let browser = writing.browser {
            known = try await findPerson(in: browser, at: now, on: connection)
        }
        if let known, known.isMember {
            return try await save(writing, of: known, at: now, on: connection)
        }
        // Whoever only answered in the book so far starts like someone new, and their badges come along.
        let reader = known.flatMap { $0.hasDiary ? nil : $0 }
        if reader != nil { known = nil }
        // Whoever comes second waits here until the first is saved. So two at once can't make four,
        // and what is asked below is still true when the entry goes in.
        let code = known == nil ? writing.invite : nil
        var invite = try await lockInvite(known?.invite, or: code, on: connection)
        var isTaken = try await isTaken(invite, on: connection)
        let left: Int
        if isOpen {
            if let known {
                // By now, it can belong to an account.
                isTaken = try await !lockTrial(known, toMove: false, on: connection)
            } else {
                try await wait(for: writing.id.uuidString, on: connection)
                // They sit down without the name tag, which is somebody else's.
                if isTaken { invite = nil }
                isTaken = false
            }
            left = try await self.left(for: known, on: connection)
        } else {
            guard let invite else { return .refused(.noInvite) }
            left = try await self.left(with: invite, at: now, on: connection)
        }

        // They pressed twice, or our answer got lost on the way. Without that answer the browser
        // can't open the diary yet, so it gets another key. The id alone isn't enough for that.
        if let author = try await findAuthor(of: writing, under: invite, at: now, on: connection) {
            if let known, known.id != author.id { return .idIsTaken }
            let isWaiting = try await takeOver(writing.id, of: author, at: now, on: connection)
            if let reader { try await move(reader, into: author, at: now, on: connection) }
            let browser = known == nil ? try await openDiary(of: author, at: now, on: connection) : nil
            let stillLeft = if isOpen { try await self.left(for: author, on: connection) } else { left }
            return .written(author.trial(left: stillLeft), newBrowser: browser, isSorted: !isWaiting)
        }

        guard !isTaken else { return .refused(.seatTaken) }
        guard left > 0 else { return .refused(.trialFull) }

        var newBrowser: SessionToken?
        var satDown: String?
        let person: Person
        if let known {
            person = known
        } else {
            guard let timeZone = writing.tickedIn else { return .refused(.ticksMissing) }
            guard !isOpen || writing.mayStart() else { return .refused(.fullToday) }
            person = try await addPerson(under: invite, in: timeZone, hasTicked: true, at: now, on: connection)
            if let reader { try await move(reader, into: person, at: now, on: connection) }
            newBrowser = try await openDiary(of: person, at: now, on: connection)
            if let invite { satDown = try await name(on: invite, on: connection) }
        }

        let isSorted = try await add(writing, of: person, at: now, on: connection)
        return .written(
            person.trial(left: left - 1), newBrowser: newBrowser, isSorted: isSorted, satDown: satDown
        )
    }

    /// Whoever is signed in writes as much as they like.
    private func save(
        _ writing: Writing, of member: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> Saved {
        // Someone who presses twice waits here until the first is saved.
        _ = try await connection.query(
            "SELECT 1 FROM users WHERE id = \(member.id) FOR NO KEY UPDATE", logger: logger
        ).collect()
        // The same as `findAuthor` and `takeOver`.
        let sentBefore = try await connection.query(
            """
            UPDATE entries SET next_try_at = \(now)
            WHERE id = \(writing.id) AND user_id = \(member.id) AND words = \(writing.words)
            RETURNING state = 'waiting'
            """,
            logger: logger
        ).collect().first?.decode(Bool.self)
        if let isWaiting = sentBefore {
            return .written(nil, newBrowser: nil, isSorted: !isWaiting)
        }

        var member = member
        var satDown: String?
        if !member.hasTicked {
            guard let timeZone = writing.tickedIn else { return .refused(.ticksMissing) }
            member.timeZone = timeZone
            satDown = try await tick(for: member, in: timeZone, at: now, on: connection)
        }
        let isSorted = try await add(writing, of: member, at: now, on: connection)
        return .written(nil, newBrowser: nil, isSorted: isSorted, satDown: satDown)
    }

    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else {
                return false
            }
            return try await undo(entry, of: person, on: connection)
        }
    }

    /// False when it isn't there, or not theirs.
    func undo(_ entry: UUID, of person: Person, on connection: PostgresConnection) async throws -> Bool {
        // If it is just being sorted, this waits, and then knows what it brought.
        let isThere = try await !connection.query(
            "SELECT 1 FROM entries WHERE id = \(entry) AND user_id = \(person.id) FOR UPDATE", logger: logger
        ).collect().isEmpty
        guard isThere else { return false }
        // The food badge it just brought goes too. One from before their latest entry is theirs for good.
        try await connection.query(
            """
            DELETE FROM user_badges USING entries
            WHERE entry_id = entries.id AND kind = 'food'
              AND entries.id = \(entry) AND entries.user_id = \(person.id) AND NOT EXISTS (
                SELECT FROM entries AS later
                WHERE later.user_id = \(person.id) AND later.written_at > entries.written_at
              )
            """,
            logger: logger
        )
        try await connection.forgetSummaries(about: entry, of: person.id, logger: logger)
        // The meals and everything else about the entry go with it.
        try await connection.query(
            "DELETE FROM entries WHERE id = \(entry) AND user_id = \(person.id)", logger: logger
        )
        return true
    }

    func edit(
        _ entry: UUID, making change: EntryChange, in browser: SessionToken, at now: Date
    ) async throws -> Bool? {
        try await postgres.withTransaction(logger: logger) { connection -> Bool? in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else { return nil }
            let row = try await connection.query(
                """
                SELECT time_zone, coalesce(edited_words, words), state = 'waiting' FROM entries
                WHERE id = \(entry) AND user_id = \(person.id) FOR UPDATE
                """,
                logger: logger
            ).collect().first
            guard let row else { return nil }
            var (zone, words, isWaiting) = try row.decode((String, String, Bool).self)

            if let new = change.words, new != words {
                try await connection.forgetSummaries(about: entry, of: person.id, logger: logger)
                // A higher number, so whoever is still sorting the old words changes nothing. The question
                // about their own words goes, because it knows where the old ones stood.
                try await connection.query(
                    """
                    UPDATE entries SET edited_words = nullif(\(new), words), own_question = NULL,
                      state = 'waiting', tries = tries + 1, next_try_at = \(now), give_up_at = NULL
                    WHERE id = \(entry) AND user_id = \(person.id)
                    """,
                    logger: logger
                )
                isWaiting = true
            }
            if let time = change.time {
                let timeZone = TimeZone(identifier: zone) ?? .gmt
                guard let chosen = moment(on: time.day, at: time.minutes, in: timeZone, noLaterThan: now)
                else { return nil }
                let chosenDay = day(of: chosen, in: timeZone)
                try await connection.query(
                    """
                    UPDATE entries SET chosen_at = \(chosen), chosen_day = \(chosenDay)::date, asked_time = NULL
                    WHERE id = \(entry) AND user_id = \(person.id)
                    """,
                    logger: logger
                )
                try await connection.moveFirst(
                    of: entry, on: time.day, of: person.id, to: chosen, on: chosenDay, logger: logger
                )
                // New words are sorted first, and then the sorter does this.
                try await hidden.give(
                    to: person.id, for: entry, at: now, in: person.timeZone, on: connection, logger: logger)
            }
            return !isWaiting
        }
    }

    func ownQuestion(
        for badge: String, of entry: UUID, in browser: SessionToken, at now: Date
    ) async throws -> Question? {
        try await postgres.withTransaction(logger: logger) { connection -> Question? in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else {
                return nil
            }
            let row = try await connection.query(
                """
                SELECT own_question FROM entries
                WHERE id = \(entry) AND user_id = \(person.id) AND badge = \(badge)
                """,
                logger: logger
            ).collect().first
            guard let row else { return nil }
            return try row.decode(Question?.self)
        }
    }

    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else {
                return false
            }
            return try await save(answer, of: person, at: now, on: connection)
        }
    }

    func save(_ answer: Answer, of person: Person, at now: Date, on connection: PostgresConnection) async throws -> Bool {
        let saved = try await connection.query(
            """
            INSERT INTO answers (user_id, entry_id, badge, question, choice, is_right, answered_at)
            SELECT user_id, id, badge, \(answer.question), \(answer.choice), \(answer.isRight), \(now)
            FROM entries
            WHERE id = \(answer.entry) AND user_id = \(person.id) AND badge = \(answer.badge)
            RETURNING 1
            """,
            logger: logger
        ).collect()
        guard !saved.isEmpty else { return false }
        if answer.isRight {
            _ = try await colour(
                answer.badge, broughtBy: answer.entry, for: person, from: person.timeZone, at: now, on: connection)
        }
        try await hidden.give(to: person.id, at: now, in: person.timeZone, on: connection, logger: logger)
        return true
    }

    func colour(
        _ badge: String, in browser: SessionToken, from timeZone: TimeZone, at now: Date
    ) async throws -> Kept? {
        try await postgres.withTransaction(logger: logger) { connection -> Kept? in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else {
                return nil
            }
            let theirs = person.hasTicked ? person.timeZone : timeZone
            let kept = try await colour(badge, for: person, from: theirs, at: now, on: connection)
            try await hidden.give(to: person.id, at: now, in: theirs, on: connection, logger: logger)
            return kept
        }
    }

    func addReader(
        colouring badge: String, from timeZone: TimeZone, at now: Date
    ) async throws -> (SessionToken, Kept) {
        try await postgres.withTransaction(logger: logger) { connection -> (SessionToken, Kept) in
            // Without their invite, so a trial with it is counted as before.
            let reader = try await addPerson(under: nil, in: timeZone, hasTicked: false, at: now, on: connection)
            let kept = try await colour(badge, for: reader, from: timeZone, at: now, on: connection)
            return (try await openDiary(of: reader, at: now, on: connection), kept)
        }
    }

    /// - Parameter entry: the one with the question. Nil for the page in the book, and then it is the latest
    ///   that brought the badge.
    private func colour(
        _ badge: String, broughtBy entry: UUID? = nil, for person: Person, from timeZone: TimeZone, at now: Date,
        on connection: PostgresConnection
    ) async throws -> Kept {
        // Answered right again, it keeps the day of the first time. Then nothing changes here, but only so
        // does the database answer with that day.
        let date = try await connection.query(
            """
            INSERT INTO user_badges (user_id, badge, day, entry_id, coloured_at)
            VALUES (\(person.id), \(badge), \(day(of: now, in: timeZone))::date, (
              SELECT id FROM entries WHERE user_id = \(person.id) AND badge = \(badge)
              ORDER BY id = \(entry) DESC, written_at DESC LIMIT 1
            ), \(now))
            ON CONFLICT (user_id, badge) DO UPDATE SET day = user_badges.day
            RETURNING day::text
            """,
            logger: logger
        ).collect()[0].decode(String.self)
        return Kept(date: date, until: person.keptUntil)
    }

    func badges(in browser: SessionToken, at now: Date) async throws -> Badges? {
        try await postgres.withTransaction(logger: logger) { connection -> Badges? in
            guard let person = try await findPerson(in: browser, at: now, on: connection) else {
                return nil
            }
            var badges = Badges(
                keptUntil: person.keptUntil, areStopped: person.areBadgesStopped,
                healthNotes: try await healthNotes(of: person, on: connection)
            )
            // In a hard time, nothing they wrote stands in front of them.
            let brought = person.areBadgesStopped ? [] : try await brought(to: person, on: connection)
            badges.coloured = try await connection.query(
                """
                SELECT badge, day::text, entry_id FROM user_badges
                WHERE user_id = \(person.id) ORDER BY coloured_at, day, badge
                """,
                logger: logger
            ).collect().map { row in
                let (id, date, entry) = try row.decode((String, String, UUID?).self)
                let quote = brought.first { $0.entry == entry && $0.badge.id == id }?.quote
                return Badges.Coloured(id: id, date: date, broughtBy: quote)
            }
            // More than one entry can have brought it. The latest is enough.
            var named = Set(badges.coloured.map(\.id))
            badges.leftOut = try await leftOut(by: person, on: connection).filter { !named.contains($0) }
            badges.waiting = brought.map(\.badge).filter { named.insert($0.id).inserted }
            return badges
        }
    }

    /// A badge and the entry that brought it.
    private struct Brought {
        var entry: UUID
        var badge: Badges.Waiting
        var quote: Badges.Quote?
    }

    /// The part of a query that says which entries of `theirs` can be quoted, as in `product/food-almanac.md`.
    static let quotable = """
        placed AS (
          -- The day they wrote an entry, and every day it is about.
          SELECT id, unnest(ARRAY[day, chosen_day]) AS day FROM theirs
          UNION ALL
          SELECT entry_id, meals.day FROM meals JOIN theirs ON theirs.id = entry_id
          UNION ALL
          SELECT entry_id, feelings.day FROM feelings JOIN theirs ON theirs.id = entry_id
        ), hard AS (
          -- Until we have read what they wrote, it may be serious.
          SELECT placed.day FROM placed JOIN theirs USING (id)
          WHERE state <> 'sorted' OR safety <> '\(EntryReading.Safety.allClear.rawValue)'
        ), quotable AS (
          SELECT id FROM theirs
          WHERE in_english
            AND NOT EXISTS (SELECT FROM placed JOIN hard USING (day) WHERE placed.id = theirs.id)
            AND NOT EXISTS (SELECT FROM claims WHERE entry_id = theirs.id AND (says_avoid OR about_dieting))
        )
        """

    /// Every badge their entries brought, the latest one first.
    private func brought(to person: Person, on connection: PostgresConnection) async throws -> [Brought] {
        try await connection.query(
            """
            WITH theirs AS (
              SELECT * FROM entries WHERE user_id = \(person.id)
            ), \(unescaped: Self.quotable), brought AS (
              SELECT id AS entry_id, badge, ARRAY[badge_food] AS foods FROM theirs WHERE badge IS NOT NULL
              UNION ALL
              SELECT entry_id, badge, ARRAY(
                SELECT food FROM unnest(\(table.withBadge.map(\.food)), \(table.withBadge.map(\.badge))) AS known (food, badge)
                WHERE known.badge = user_badges.badge
              )
              FROM user_badges WHERE user_id = \(person.id) AND kind = 'food'
            )
            SELECT theirs.id, brought.badge, coalesce(edited_words, theirs.words),
              coalesce(meal.day, chosen_day, theirs.day)::text, dish, meal.words,
              theirs.id IN (SELECT id FROM quotable)
            FROM brought JOIN theirs ON theirs.id = entry_id LEFT JOIN LATERAL (
              -- The one with the food that brought it, or else the first.
              SELECT meals.day, dish, meal_foods.words
              FROM meals LEFT JOIN meal_foods ON meal_id = meals.id AND food = ANY(foods)
              WHERE entry_id = theirs.id ORDER BY food IS NULL, meals.position, meal_foods.position LIMIT 1
            ) AS meal ON true
            ORDER BY written_at DESC
            """,
            logger: logger
        ).collect().map { row in
            let (entry, badge, words, date, dish, food, mayBeQuoted) = try row.decode(
                (UUID, String, String, String, String?, String?, Bool).self
            )
            guard mayBeQuoted else { return Brought(entry: entry, badge: .init(id: badge)) }
            let meal = dish.map { Badges.Meal(date: date, dish: $0, food: food) }
            return Brought(
                entry: entry, badge: .init(id: badge, meal: meal), quote: .init(date: date, words: words)
            )
        }
    }

    func entries(
        with food: String, in browser: SessionToken, at now: Date
    ) async throws -> [Badges.Quote] {
        try await postgres.withTransaction(logger: logger) { connection -> [Badges.Quote] in
            guard let person = try await findPerson(in: browser, at: now, on: connection), !person.areBadgesStopped
            else { return [] }
            let foods = table.withBadge.filter { $0.badge == food }.map(\.food)
            return try await connection.query(
                """
                WITH theirs AS (
                  SELECT * FROM entries WHERE user_id = \(person.id)
                ), \(unescaped: Self.quotable)
                SELECT meals.day::text, coalesce(edited_words, words)
                FROM meals JOIN theirs ON theirs.id = entry_id
                WHERE theirs.id IN (SELECT id FROM quotable)
                  AND EXISTS (SELECT FROM meal_foods WHERE meal_id = meals.id AND food = ANY(\(foods)))
                GROUP BY theirs.id, meals.day, edited_words, words, written_at
                ORDER BY meals.day DESC, written_at DESC LIMIT \(Self.daysOfAFood)
                """,
                logger: logger
            ).collect().map { row in
                let (date, words) = try row.decode((String, String).self)
                return Badges.Quote(date: date, words: words)
            }
        }
    }

    func leaveOut(_ food: String, _ isLeftOut: Bool, in browser: SessionToken, at now: Date) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return false }
            try await connection.query(
                """
                UPDATE users SET foods_left_out = array_remove(foods_left_out, \(food))
                  || CASE WHEN \(isLeftOut) THEN ARRAY[\(food)] ELSE '{}' END
                WHERE id = \(person.id)
                """,
                logger: logger
            )
            return true
        }
    }

    private func leftOut(by person: Person, on connection: PostgresConnection) async throws -> [String] {
        try await connection.query(
            "SELECT unnest(foods_left_out) FROM users WHERE id = \(person.id)", logger: logger
        ).collect().map { try $0.decode(String.self) }
    }

    func margin(
        of section: String, aboutMeals: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Margin? {
        try await postgres.withTransaction(logger: logger) { connection -> Margin? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            var margin = Margin(healthNotes: try await healthNotes(of: person, on: connection))
            margin.note = try await connection.query(
                """
                SELECT coalesce(note, '') FROM user_badges LEFT JOIN user_sections AS theirs
                  ON theirs.user_id = user_badges.user_id AND section = badge
                WHERE user_badges.user_id = \(person.id) AND badge = \(section)
                """,
                logger: logger
            ).collect().first?.decode(String.self)
            guard !person.areBadgesStopped else { return margin }
            let latest = try await connection.query(
                """
                WITH theirs AS (
                  SELECT * FROM entries WHERE user_id = \(person.id)
                ), \(unescaped: Self.quotable)
                SELECT coalesce(meal.day, chosen_day, theirs.day)::text AS date, coalesce(edited_words, words),
                  meal.day IS NOT NULL,
                  -- Where `days` has it: with what they felt or ate, and never in the future.
                  least(coalesce(
                    meal.day,
                    (SELECT day FROM feelings WHERE entry_id = theirs.id ORDER BY position LIMIT 1),
                    (SELECT day FROM meals WHERE entry_id = theirs.id ORDER BY position LIMIT 1),
                    chosen_day, theirs.day
                  ), \(day(of: now, in: person.timeZone))::date)::text,
                  coalesce(
                    meal.eaten_at,
                    (SELECT felt_at FROM feelings WHERE entry_id = theirs.id ORDER BY position LIMIT 1),
                    (SELECT meals.eaten_at FROM meals WHERE entry_id = theirs.id ORDER BY position LIMIT 1),
                    chosen_at, written_at
                  ), time_zone
                FROM theirs LEFT JOIN LATERAL (
                  -- The one with the food that fits, or else the first.
                  SELECT meals.day, meals.eaten_at
                  FROM meals LEFT JOIN meal_foods ON meal_id = meals.id AND food = fits ->> \(section)
                  WHERE entry_id = theirs.id AND \(aboutMeals)
                  ORDER BY food IS NULL, meals.position LIMIT 1
                ) AS meal ON true
                WHERE fits ? \(section) AND theirs.id IN (SELECT id FROM quotable)
                ORDER BY date DESC, written_at DESC LIMIT 1
                """,
                logger: logger
            ).collect().first?.decode((String, String, Bool, String, Date, String).self)
            if let (date, words, isMeal, day, moment, zone) = latest {
                margin.latest = Badges.Quote(date: date, words: words)
                margin.isMeal = isMeal
                margin.day = day
                margin.time = time(of: moment, in: TimeZone(identifier: zone) ?? .gmt)
            }
            return margin
        }
    }

    func write(
        _ note: String, inMarginOf section: String, in browser: SessionToken, at now: Date
    ) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return false }
            let today = day(of: now, in: person.timeZone)
            let cameBack = try await connection.query(
                """
                INSERT INTO user_sections (user_id, section, note, changed_at)
                SELECT user_id, badge, \(note), \(now) FROM user_badges
                WHERE user_id = \(person.id) AND badge = \(section)
                ON CONFLICT (user_id, section) DO UPDATE SET note = excluded.note, changed_at = excluded.changed_at
                RETURNING (
                  SELECT day < \(today)::date FROM user_badges WHERE user_id = \(person.id) AND badge = \(section)
                )
                """,
                logger: logger
            ).collect().first?.decode(Bool.self)
            if note.allSatisfy(\.isWhitespace) {
                try await connection.query(
                    "DELETE FROM user_sections WHERE user_id = \(person.id) AND section = \(section)", logger: logger
                )
            } else if cameBack == true {
                try await hidden.give(
                    to: person.id, .secondLook, at: now, in: person.timeZone, on: connection, logger: logger)
            }
            return cameBack != nil
        }
    }

    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays? {
        try await days(in: browser, day: nil, at: now)
    }

    func oneDay(_ date: String, in browser: SessionToken, at now: Date) async throws -> LatestDays? {
        let found = try await days(in: browser, day: date, at: now)
        return found?.days.isEmpty == false ? found : nil
    }

    private func days(in browser: SessionToken, day wanted: String?, at now: Date) async throws -> LatestDays? {
        try await postgres.withTransaction(logger: logger) { connection -> LatestDays? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.hasDiary
            else { return nil }
            return try await days(of: person, day: wanted, at: now, on: connection)
        }
    }

    /// - Parameters:
    ///   - wanted: one day, which isn't there when they wrote nothing on it. Nil for the latest ones, and then today
    ///     is always there.
    ///   - only: one entry, on the days it is about, and nothing else.
    func days(
        of person: Person, day wanted: String? = nil, only: UUID? = nil, at now: Date, on connection: PostgresConnection
    ) async throws -> LatestDays {
        let today = day(of: now, in: person.timeZone)
        let answers = try await answers(of: person, on: connection)
        let rows = try await connection.query(
            """
            WITH found AS (
              SELECT entry_id, meals.day, eaten_at AS moment
              FROM meals JOIN entries ON entries.id = entry_id WHERE user_id = \(person.id)
              UNION ALL
              SELECT entry_id, feelings.day, felt_at
              FROM feelings JOIN entries ON entries.id = entry_id WHERE user_id = \(person.id)
            ), placed AS (
              -- Without a meal or a feeling, or before it's sorted, an entry is on the day they wrote it,
              -- unless they chose another time.
              SELECT id, coalesce(found.day, chosen_day, entries.day) AS stands_on,
                coalesce(min(moment), chosen_at, written_at) AS moment
              FROM entries LEFT JOIN found ON entry_id = id
              WHERE user_id = \(person.id) GROUP BY id, found.day
            )
            SELECT entries.id, coalesce(edited_words, entries.words), moment, moment = written_at, time_zone,
              least(stands_on, \(today)::date)::text, least(entries.day, \(today)::date)::text,
              state, safety, sorted_at,
              EXISTS (SELECT FROM meals WHERE entry_id = entries.id) AND NOT EXISTS (
                SELECT FROM meals JOIN meal_foods ON meal_id = meals.id WHERE entry_id = entries.id
              ),
              EXISTS (SELECT FROM health_notes WHERE entry_id = entries.id),
              ARRAY(
                SELECT food FROM meals JOIN meal_foods ON meal_id = meals.id
                WHERE entry_id = entries.id AND meals.day = stands_on AND food IS NOT NULL
                ORDER BY meals.position, meal_foods.position
              ),
              entries.badge, brought.starts_at, brought.words, coloured.day::text, own_question,
              stands_on = (SELECT min(stands_on) FROM placed), new_food.badge,
              (
                SELECT badge FROM user_badges WHERE entry_id = entries.id AND kind = 'hidden' ORDER BY badge LIMIT 1
              ),
              CASE WHEN (SELECT count(DISTINCT id) FROM placed) = 1 THEN more_to_learn END,
              asked_meal IS NOT NULL AND NOT EXISTS (SELECT FROM meals WHERE entry_id = entries.id)
            FROM placed JOIN entries ON entries.id = placed.id
            LEFT JOIN user_badges AS coloured
              ON coloured.user_id = entries.user_id AND coloured.badge = entries.badge
            LEFT JOIN user_badges AS new_food ON new_food.entry_id = entries.id AND new_food.kind = 'food'
            LEFT JOIN LATERAL (
              SELECT starts_at, meal_foods.words FROM meals JOIN meal_foods ON meal_id = meals.id
              WHERE entry_id = entries.id AND food = badge_food AND starts_at IS NOT NULL
              ORDER BY meals.position, meal_foods.position LIMIT 1
            ) brought ON true
            WHERE entries.user_id = \(person.id) AND CASE
              WHEN \(only)::uuid IS NOT NULL THEN entries.id = \(only)
              WHEN \(wanted)::text IS NOT NULL THEN least(stands_on, \(today)::date) = \(wanted)::date
              -- After a flight to the west, an entry can be from tomorrow. It waits for its day here.
              ELSE stands_on >= \(today)::date
                OR stands_on IN (
                  SELECT DISTINCT stands_on FROM placed WHERE stands_on < \(today)::date
                  ORDER BY stands_on DESC LIMIT 3
                )
            END
            ORDER BY least(stands_on, \(today)::date) DESC, moment, written_at
            """,
            logger: logger
        )
        var days = wanted == nil && only == nil ? [Day(date: today, entries: [])] : []
        for try await (
            id, words, moment, isAboutNow, zone, date, writtenOn, state, safety, sortedAt, isVague, mentionsHealth,
            foods, badge, start, food, colouredOn, own, isOnFirstDay, newFood, hidden, moreToLearn, isNoMeal
        ) in rows.decode(
            (
                UUID, String, Date, Bool, String, String, String, String, String?, Date?, Bool, Bool, [String],
                String?, Int?, String?, String?, Question?, Bool, String?, String?, Int?, Bool
            ).self
        ) {
            if days.last?.date != date {
                days.append(Day(date: date, entries: []))
            }
            if isOnFirstDay { days[days.count - 1].isFirst = true }
            let timeZone = TimeZone(identifier: zone) ?? .gmt
            days[days.count - 1].entries.append(
                Entry(
                    id: id, words: words, time: time(of: moment, in: timeZone),
                    // The database only takes these three.
                    state: .init(rawValue: state) ?? .waiting,
                    safety: safety.flatMap(EntryReading.Safety.init) ?? .allClear,
                    isVague: isVague,
                    isNoMeal: isNoMeal,
                    mentionsHealth: mentionsHealth,
                    foods: foods,
                    badge: badge.map { badge in
                        var brought = EntryBadge(id: badge, colouredOn: colouredOn, ownQuestion: own)
                        for var answer in answers where answer.badge == badge {
                            answer.given.isElsewhere = answer.entry != id
                            brought.answers.append(answer.given)
                        }
                        if let start, let food { brought.broughtBy = .init(start: start, length: food.utf16.count) }
                        return brought
                    },
                    newFood: newFood,
                    hidden: hidden,
                    moreToLearn: moreToLearn,
                    isFromToday: writtenOn == today || sortedAt.map { day(of: $0, in: person.timeZone) } == today,
                    isAboutNow: isAboutNow
                )
            )
        }
        // Any entry would be here, so there is none.
        if let day = days.first, days.count == 1, day.entries.isEmpty { days[0].isFirst = true }
        let coloured = try await connection.query(
            "SELECT badge FROM user_badges WHERE user_id = \(person.id) AND kind = 'knowledge'", logger: logger
        ).collect().map { try $0.decode(String.self) }
        let last = try await lastWeek(of: person, at: now, on: connection)
        return LatestDays(
            days: days, isMember: person.isMember, areBadgesStopped: person.areBadgesStopped,
            healthNotes: try await healthNotes(of: person, on: connection), coloured: Set(coloured),
            weekInToday: last.isInToday ? last.monday : nil
        )
    }

    func settings(
        in browser: SessionToken, changing change: SettingsChange, at now: Date
    ) async throws -> DiarySettings? {
        try await postgres.withTransaction(logger: logger) { connection -> DiarySettings? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            try await make(change, for: person, at: now, on: connection)
            let row = try await connection.query(
                """
                SELECT email, (SELECT count(*) FROM entries WHERE user_id = users.id),
                  -- An entry stands on the same day as in `days`.
                  (
                    SELECT min(coalesce(found.day, chosen_day, entries.day))::text
                    FROM entries LEFT JOIN (
                      SELECT entry_id, day FROM meals UNION ALL SELECT entry_id, day FROM feelings
                    ) found ON entry_id = id
                    WHERE user_id = users.id
                  ),
                  CASE WHEN adult_at IS NOT NULL THEN time_zone END,
                  \(unescaped: Mealtimes.columns), badges_stopped_at,
                  chat IS NOT NULL, mealtime_questions_since IS NOT NULL, coalesce(meals_not_asked, '{}'),
                  after_meal_questions_since IS NOT NULL, monday_email_since IS NOT NULL
                FROM users LEFT JOIN telegram_links ON user_id = id AND chat IS NOT NULL
                WHERE id = \(person.id)
                """,
                logger: logger
            ).collect()[0]
            let (
                email, entries, begunOn, timeZone, breakfast, lunch, dinner, badgesStoppedAt, isTelegramConnected,
                asksAtMealtimes, notAsked, asksAfterMeals, getsMondayEmail
            ) = try row.decode(
                (String?, Int, String?, String?, Int?, Int?, Int?, Date?, Bool, Bool, [String], Bool, Bool).self)
            return DiarySettings(
                email: email, entries: entries, begunOn: begunOn,
                timeZone: timeZone.map { TimeZone(identifier: $0) ?? .gmt },
                mealtimes: Mealtimes(breakfast: breakfast, lunch: lunch, dinner: dinner),
                healthNotes: try await healthNotes(of: person, on: connection),
                badgesStoppedAt: badgesStoppedAt,
                isTelegramConnected: isTelegramConnected,
                questions: BotQuestions(
                    atMealtimes: asksAtMealtimes,
                    meals: Mealtimes.Meal.allCases.filter { !notAsked.contains($0.rawValue) },
                    afterMeals: asksAfterMeals),
                getsMondayEmail: getsMondayEmail
            )
        }
    }

    private func make(
        _ change: SettingsChange, for person: Person, at now: Date, on connection: PostgresConnection
    ) async throws {
        func update(_ query: PostgresQuery) async throws {
            try await connection.query(query, logger: logger)
        }
        if let timeZone = change.timeZone {
            // What they wrote before keeps its day.
            try await update("UPDATE users SET time_zone = \(timeZone.identifier) WHERE id = \(person.id)")
        }
        if let mealtimes = change.mealtimes {
            try await update(
                """
                UPDATE users SET breakfast = time '0:00' + \(mealtimes.breakfast) * interval '1 minute',
                  lunch = time '0:00' + \(mealtimes.lunch) * interval '1 minute',
                  dinner = time '0:00' + \(mealtimes.dinner) * interval '1 minute'
                WHERE id = \(person.id)
                """)
        }
        if let note = change.forget {
            try await update(
                """
                DELETE FROM health_notes USING entries
                WHERE entries.id = entry_id AND user_id = \(person.id) AND kind = \(note.rawValue)
                """)
        }
        if let questions = change.questions {
            let notAsked = Mealtimes.Meal.allCases.filter { !questions.meals.contains($0) }.map(\.rawValue)
            // They know about them, so the bot doesn't ask any more whether to turn them on.
            try await update(
                """
                UPDATE telegram_links SET questions_offered_at = coalesce(questions_offered_at, \(now)),
                  mealtime_questions_since =
                    CASE WHEN \(questions.atMealtimes) THEN coalesce(mealtime_questions_since, \(now)) END,
                  after_meal_questions_since =
                    CASE WHEN \(questions.afterMeals) THEN coalesce(after_meal_questions_since, \(now)) END,
                  meals_not_asked = \(notAsked)
                WHERE user_id = \(person.id) AND chat IS NOT NULL
                """)
        }
        if let isOn = change.mondayEmail {
            // The key is the same each time, so the link in an old email goes on working.
            try await update(
                """
                UPDATE users SET monday_email_since = CASE WHEN \(isOn) THEN coalesce(monday_email_since, \(now)) END,
                  monday_email_key = coalesce(monday_email_key, \(EmailKey().text))
                WHERE id = \(person.id)
                """)
        }
        if change.closesTelegramLine {
            try await update("UPDATE users SET telegram_line_closed_at = \(now) WHERE id = \(person.id)")
        }
        switch change.badges {
        case .turnOn:
            try await update("UPDATE users SET badges_stopped_at = NULL WHERE id = \(person.id)")
        case .stopAgain(let since):
            try await update("UPDATE users SET badges_stopped_at = \(min(since, now)) WHERE id = \(person.id)")
        case nil:
            break
        }
    }

    /// Whole rows, so a new column is in it by itself. Left out is only what says nothing about them: the
    /// hash of their invite, when the sorter tries again, and what the place in the file says already.
    func everything(in browser: SessionToken, at now: Date) async throws -> String? {
        try await postgres.withTransaction(logger: logger) { connection -> String? in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return nil }
            return try await connection.query(
                """
                SELECT jsonb_pretty(jsonb_build_object(
                  'account', to_jsonb(users) - '{id,invite_id,monday_email_key}'::text[],
                  'invite', (
                    SELECT to_jsonb(invites) - '{id,code_hash}'::text[] FROM invites WHERE id = users.invite_id
                  ),
                  'entries', (
                    SELECT coalesce(jsonb_agg(
                      to_jsonb(entries) - '{user_id,tries,next_try_at,give_up_at,message_to_answer}'::text[]
                        || jsonb_build_object(
                        'meals', (
                          SELECT coalesce(jsonb_agg(
                            to_jsonb(meals) - '{entry_id,position}'::text[] || jsonb_build_object(
                              'foods', (
                                SELECT coalesce(jsonb_agg(
                                  to_jsonb(meal_foods) - '{meal_id,position}'::text[] ORDER BY position
                                ), '[]')
                                FROM meal_foods WHERE meal_id = meals.id
                              )
                            ) ORDER BY position
                          ), '[]')
                          FROM meals WHERE entry_id = entries.id
                        ),
                        'feelings', (
                          SELECT coalesce(jsonb_agg(
                            to_jsonb(feelings) - '{entry_id,position}'::text[] ORDER BY position
                          ), '[]')
                          FROM feelings WHERE entry_id = entries.id
                        ),
                        'claims', (
                          SELECT coalesce(jsonb_agg(
                            to_jsonb(claims) - '{entry_id,position}'::text[] ORDER BY position
                          ), '[]')
                          FROM claims WHERE entry_id = entries.id
                        ),
                        'health_notes', (
                          SELECT coalesce(jsonb_agg(
                            to_jsonb(health_notes) - 'entry_id' ORDER BY kind
                          ), '[]')
                          FROM health_notes WHERE entry_id = entries.id
                        )
                      ) ORDER BY written_at
                    ), '[]')
                    FROM entries WHERE user_id = users.id
                  ),
                  'badges', (
                    SELECT coalesce(jsonb_agg(to_jsonb(user_badges) - 'user_id' ORDER BY day, badge), '[]')
                    FROM user_badges WHERE user_id = users.id
                  ),
                  'margins', (
                    SELECT coalesce(jsonb_agg(to_jsonb(user_sections) - 'user_id' ORDER BY changed_at), '[]')
                    FROM user_sections WHERE user_id = users.id
                  ),
                  'answers', (
                    SELECT coalesce(jsonb_agg(
                      to_jsonb(answers) - '{id,user_id}'::text[] ORDER BY answered_at
                    ), '[]')
                    FROM answers WHERE user_id = users.id
                  ),
                  'challenges', (
                    SELECT coalesce(jsonb_agg(to_jsonb(page_stamps) - 'user_id' ORDER BY chapter), '[]')
                    FROM page_stamps WHERE user_id = users.id
                  ),
                  'weeks', (
                    SELECT coalesce(jsonb_agg(
                      to_jsonb(weekly_summaries) - '{user_id,asked_at,thrown_away}'::text[] ORDER BY monday
                    ), '[]')
                    FROM weekly_summaries
                    WHERE user_id = users.id AND num_nonnulls(words, sent_at, emailed_at) > 0
                  ),
                  'telegram', (
                    SELECT to_jsonb(telegram_links) - '{user_id,code_hash}'::text[] || jsonb_build_object(
                      'asked_about', (
                        SELECT coalesce(jsonb_agg(
                          to_jsonb(bot_prompts) - '{user_id,message}'::text[] ORDER BY asked_at
                        ), '[]')
                        FROM bot_prompts WHERE user_id = users.id
                      )
                    )
                    FROM telegram_links WHERE user_id = users.id
                  )
                ))
                FROM users WHERE id = \(person.id)
                """,
                logger: logger
            ).collect()[0].decode(String.self)
        }
    }

    func deleteAccount(in browser: SessionToken, at now: Date) async throws -> Bool {
        try await postgres.withTransaction(logger: logger) { connection -> Bool in
            guard let person = try await findPerson(in: browser, at: now, on: connection), person.isMember
            else { return false }
            // First the invite and then the user, like signing in. Otherwise the two could wait for
            // each other.
            let invite = try await lockInvite(person.invite, or: nil, on: connection)
            // Everything else hangs on the user.
            try await connection.query("DELETE FROM users WHERE id = \(person.id)", logger: logger)
            if let invite {
                // A trial on the same invite, in another browser, stays until its date.
                try await connection.query("DELETE FROM invites WHERE id = \(invite)", logger: logger)
            }
            return true
        }
    }

    // MARK: Steps

    struct Person {
        var id: UUID
        /// Nil once the invite is deleted, and for whoever only answered in the book.
        var invite: UUID?
        var timeZone: TimeZone
        /// Nil once they are signed in.
        var expiresAt: Date?
        var areBadgesStopped = false
        /// Both boxes, before their first entry.
        var hasTicked = true

        var isMember: Bool { expiresAt == nil }
        /// Otherwise they only answered in the book so far.
        var hasDiary: Bool { isMember || hasTicked }
        /// The day on which everything of theirs is deleted. Nil once they are signed in.
        var keptUntil: String? { expiresAt.map { day(of: $0, in: timeZone) } }

        func trial(left: Int) -> Trial? {
            keptUntil.map { Trial(left: left, keptUntil: $0) }
        }
    }

    private struct GivenAnswer {
        var entry: UUID?
        var badge: String
        var given: EntryBadge.Given
    }

    /// Everything they answered in Today, the earliest first.
    private func answers(
        of person: Person, on connection: PostgresConnection
    ) async throws -> [GivenAnswer] {
        // An answer from before task S.3 was always to the question of the book.
        try await connection.query(
            """
            SELECT entry_id, badge, coalesce(question, badge || '-book'), choice, is_right
            FROM answers WHERE user_id = \(person.id) ORDER BY answered_at
            """,
            logger: logger
        ).collect().map { row in
            let (entry, badge, question, choice, isRight) = try row.decode(
                (UUID?, String, String, String?, Bool).self
            )
            return GivenAnswer(
                entry: entry, badge: badge, given: .init(question: question, choice: choice, isRight: isRight))
        }
    }

    func healthNotes(
        of person: Person, on connection: PostgresConnection
    ) async throws -> Set<EntryReading.HealthNote> {
        let kinds = try await connection.query(
            """
            SELECT DISTINCT kind FROM health_notes JOIN entries ON entries.id = entry_id
            WHERE user_id = \(person.id)
            """,
            logger: logger
        ).collect().map { try $0.decode(String.self) }
        return Set(kinds.compactMap(EntryReading.HealthNote.init))
    }

    /// Whoever can open their diary in this browser, unless their seven days are over.
    func findPerson(
        in browser: SessionToken, at now: Date, on connection: PostgresConnection
    ) async throws -> Person? {
        try await onePerson(
            """
            SELECT users.id, invite_id, time_zone, users.expires_at, badges_stopped_at IS NOT NULL,
              adult_at IS NOT NULL AND ai_consent_at IS NOT NULL
            FROM sessions JOIN users ON users.id = user_id
            WHERE token_hash = \(browser.hash)
              AND sessions.expires_at > \(now) AND (users.expires_at IS NULL OR users.expires_at > \(now))
            """,
            on: connection
        )
    }

    /// Whoever is signed in with this account. Their email address may be a new one by now.
    private func findMember(
        _ account: GoogleAccount, on connection: PostgresConnection
    ) async throws -> Person? {
        try await onePerson(
            """
            UPDATE users SET email = \(account.email) WHERE google_id = \(account.id)
            RETURNING id, invite_id, time_zone, expires_at, badges_stopped_at IS NOT NULL,
              adult_at IS NOT NULL AND ai_consent_at IS NOT NULL
            """,
            on: connection
        )
    }

    /// Whoever wrote this entry already, with the same words and the same invite. Once the site is open, the
    /// invite doesn't matter: the browser made up the id, so nobody else knows it. While the entry is just being
    /// deleted, this waits, and then it's nobody.
    private func findAuthor(
        of writing: Writing, under invite: UUID?, at now: Date, on connection: PostgresConnection
    ) async throws -> Person? {
        try await onePerson(
            """
            SELECT users.id, invite_id, users.time_zone, expires_at, badges_stopped_at IS NOT NULL, true
            FROM entries JOIN users ON users.id = user_id
            WHERE entries.id = \(writing.id) AND words = \(writing.words)
              AND (invite_id = \(invite) OR \(isOpen)) AND expires_at > \(now)
            FOR UPDATE OF entries
            """,
            on: connection
        )
    }

    /// Whoever sends an entry again waits for its result now, so nobody else sorts it any more: the first
    /// request could find that it doesn't belong here, after this one said it's saved. False when nothing
    /// is left to sort.
    private func takeOver(
        _ entry: UUID, of person: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> Bool {
        try await !connection.query(
            """
            UPDATE entries SET next_try_at = \(now)
            WHERE id = \(entry) AND user_id = \(person.id) AND state = 'waiting' RETURNING 1
            """,
            logger: logger
        ).collect().isEmpty
    }

    /// Someone without an account, for seven days.
    private func addPerson(
        under invite: UUID?, in timeZone: TimeZone, hasTicked: Bool, at now: Date,
        on connection: PostgresConnection
    ) async throws -> Person {
        let person = Person(
            id: UUID(),
            invite: invite,
            timeZone: timeZone,
            expiresAt: now.addingTimeInterval(Self.trialSeconds),
            hasTicked: hasTicked
        )
        let tickedAt = hasTicked ? now : nil
        try await connection.query(
            """
            INSERT INTO users (id, invite_id, time_zone, adult_at, ai_consent_at, created_at, expires_at)
            VALUES (\(person.id), \(invite), \(timeZone.identifier), \(tickedAt), \(tickedAt), \(now),
              \(person.expiresAt))
            """,
            logger: logger
        )
        return person
    }

    /// The trial becomes their diary, with everything in it. Answers with the number of its entries, or nil when
    /// another account just came with this trial.
    private func keep(
        _ trial: Person, for account: GoogleAccount, with invite: UUID?, on connection: PostgresConnection
    ) async throws -> Int? {
        guard try await lockTrial(trial, on: connection) else { return nil }
        try await connection.query(
            """
            UPDATE users SET google_id = \(account.id), email = \(account.email), invite_id = \(invite),
              expires_at = NULL
            WHERE id = \(trial.id)
            """,
            logger: logger
        )
        return try await connection.query(
            "SELECT count(*) FROM entries WHERE user_id = \(trial.id)", logger: logger
        ).collect()[0].decode(Int.self)
    }

    /// Everything of the trial goes into the diary they have already, and the trial goes away. Answers with
    /// the number of its entries. It does the same for whoever only answered in the book.
    @discardableResult
    private func move(
        _ trial: Person, into member: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> Int {
        // For the second of two at the same moment, it is gone by now, or it has become the diary itself.
        guard try await lockTrial(trial, on: connection) else { return 0 }

        // If Claude is reading one right now, that answer would still go to the trial, so nobody saves it.
        // The next try comes right away.
        let entries = try await connection.query(
            """
            UPDATE entries SET user_id = \(member.id), next_try_at = least(next_try_at, \(now))
            WHERE user_id = \(trial.id) RETURNING 1
            """,
            logger: logger
        ).collect().count
        try await connection.query(
            "UPDATE answers SET user_id = \(member.id) WHERE user_id = \(trial.id)", logger: logger
        )
        // A badge that is coloured in on both sides keeps the earlier day.
        try await connection.query(
            """
            INSERT INTO user_badges (user_id, badge, kind, day, entry_id, coloured_at)
            SELECT \(member.id), badge, kind, day, entry_id, coloured_at FROM user_badges WHERE user_id = \(trial.id)
            ON CONFLICT (user_id, badge) DO UPDATE SET day = excluded.day, coloured_at = excluded.coloured_at,
              entry_id = coalesce(excluded.entry_id, user_badges.entry_id)
              WHERE excluded.day < user_badges.day
            """,
            logger: logger
        )
        // Stopped on either side, badges stay stopped. The ticks, and the time zone that came with them,
        // only count for someone who signed in before writing anything.
        try await connection.query(
            """
            UPDATE users SET badges_stopped_at = least(users.badges_stopped_at, trial.badges_stopped_at),
              time_zone = CASE WHEN users.adult_at IS NULL THEN trial.time_zone ELSE users.time_zone END,
              adult_at = coalesce(users.adult_at, trial.adult_at),
              ai_consent_at = coalesce(users.ai_consent_at, trial.ai_consent_at)
            FROM users AS trial WHERE users.id = \(member.id) AND trial.id = \(trial.id)
            """,
            logger: logger
        )
        try await connection.query("DELETE FROM users WHERE id = \(trial.id)", logger: logger)
        return entries
    }

    /// Someone who signs in before writing anything. The two ticks, and with them the time zone, come with
    /// their first entry.
    private func addMember(
        _ account: GoogleAccount, with invite: UUID?, at now: Date, on connection: PostgresConnection
    ) async throws -> Person {
        let person = Person(id: UUID(), invite: invite, timeZone: .gmt, expiresAt: nil, hasTicked: false)
        try await connection.query(
            """
            INSERT INTO users (id, invite_id, google_id, email, time_zone, created_at)
            VALUES (\(person.id), \(invite), \(account.id), \(account.email), \(person.timeZone.identifier), \(now))
            """,
            logger: logger
        )
        return person
    }

    /// Puts the entry into the diary. False when Claude still has to sort it.
    private func add(
        _ writing: Writing, of person: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> Bool {
        let isSorted = writing.saveAs == .words
        try await connection.query(
            """
            INSERT INTO entries (id, user_id, words, written_at, time_zone, day, next_try_at, state, ate_it)
            VALUES (\(writing.id), \(person.id), \(writing.words), \(now), \(person.timeZone.identifier),
              \(day(of: now, in: person.timeZone))::date, \(now), \(isSorted ? "sorted" : "waiting"),
              \(writing.saveAs == .meal))
            """,
            logger: logger
        )
        return isSorted
    }

    /// Lets one more browser open the diary of this person.
    private func openDiary(
        of person: Person, at now: Date, on connection: PostgresConnection
    ) async throws -> SessionToken {
        let browser = SessionToken()
        let later = now.addingTimeInterval(SessionToken.secondsWithoutAVisit)
        try await connection.query(
            "INSERT INTO sessions (token_hash, user_id, expires_at) VALUES (\(browser.hash), \(person.id), \(later))",
            logger: logger
        )
        return browser
    }

    private func lockInvite(
        _ id: UUID?, or code: InviteCode?, on connection: PostgresConnection
    ) async throws -> UUID? {
        let query: PostgresQuery
        if let id {
            query = "SELECT id FROM invites WHERE id = \(id) FOR UPDATE"
        } else if let code {
            query = "SELECT id FROM invites WHERE code_hash = \(code.hash) FOR UPDATE"
        } else {
            return nil
        }
        return try await connection.query(query, logger: logger).collect().first?.decode(UUID.self)
    }

    /// False when it is gone, or belongs to an account by now. While an answer of Claude is just being saved, this
    /// waits. "NO KEY" still lets another tab of theirs in, which may be changing an entry. Before the trial moves
    /// into a diary, that has to be done.
    private func lockTrial(
        _ trial: Person, toMove: Bool = true, on connection: PostgresConnection
    ) async throws -> Bool {
        try await !connection.query(
            """
            SELECT 1 FROM users WHERE id = \(trial.id) AND google_id IS NULL
            FOR \(unescaped: toMove ? "UPDATE" : "NO KEY UPDATE")
            """,
            logger: logger
        ).collect().isEmpty
    }

    /// The second of two with the same name waits here until the first is done. For someone we have nothing of yet
    /// that they could wait for.
    private func wait(for name: String, on connection: PostgresConnection) async throws {
        _ = try await connection.query(
            "SELECT pg_advisory_xact_lock(hashtextextended(\(name), 0))", logger: logger
        ).collect()
    }

    /// Both boxes, for someone who signed in without a trial. Answers with the name on their invite.
    func tick(
        for member: Person, in timeZone: TimeZone, at now: Date, on connection: PostgresConnection
    ) async throws -> String? {
        try await connection.query(
            """
            UPDATE users SET time_zone = \(timeZone.identifier), adult_at = \(now), ai_consent_at = \(now)
            WHERE id = \(member.id)
            """,
            logger: logger
        )
        guard let invite = member.invite else { return nil }
        return try await name(on: invite, on: connection)
    }

    private func name(on invite: UUID, on connection: PostgresConnection) async throws -> String? {
        try await connection.query(
            "SELECT name FROM invites WHERE id = \(invite)", logger: logger
        ).collect().first?.decode(String.self)
    }

    /// How many entries an invite has left. A trial that ran out no longer counts, so its link starts over.
    private func left(with invite: UUID, at now: Date, on connection: PostgresConnection) async throws -> Int {
        let written = try await connection.query(
            """
            SELECT count(*) FROM entries JOIN users ON users.id = user_id
            WHERE invite_id = \(invite) AND expires_at > \(now)
            """,
            logger: logger
        ).collect()[0].decode(Int.self)
        return max(0, trialEntries - written)
    }

    /// How many entries are left of someone's own trial, or of a new one.
    private func left(for person: Person?, on connection: PostgresConnection) async throws -> Int {
        let written = try await connection.query(
            "SELECT count(*) FROM entries WHERE user_id = \(person?.id)", logger: logger
        ).collect()[0].decode(Int.self)
        return max(0, trialEntries - written)
    }

    /// Whether it belongs to a Google account by now.
    private func isTaken(_ invite: UUID?, on connection: PostgresConnection) async throws -> Bool {
        try await connection.query(
            "SELECT EXISTS (SELECT FROM users WHERE invite_id = \(invite) AND google_id IS NOT NULL)", logger: logger
        ).collect()[0].decode(Bool.self)
    }

    /// The one they signed in with. Its name tag is on the first page of their diary.
    private func invite(of person: Person, on connection: PostgresConnection) async throws -> Invite? {
        let rows = try await connection.query(
            "SELECT name, line, foods FROM invites WHERE id = \(person.invite)", logger: logger
        )
        for try await (name, line, foods) in rows.decode((String, String?, [String]).self) {
            return Invite(name: name, line: line, foods: foods, isTaken: true)
        }
        return nil
    }

    private func onePerson(
        _ query: PostgresQuery, on connection: PostgresConnection
    ) async throws -> Person? {
        try await people(query, on: connection).first
    }

    func people(_ query: PostgresQuery, on connection: PostgresConnection) async throws -> [Person] {
        try await connection.query(query, logger: logger).collect().map { row in
            let (id, invite, zone, expiresAt, areBadgesStopped, hasTicked) = try row.decode(
                (UUID, UUID?, String, Date?, Bool, Bool).self
            )
            return Person(
                id: id, invite: invite, timeZone: TimeZone(identifier: zone) ?? .gmt, expiresAt: expiresAt,
                areBadgesStopped: areBadgesStopped, hasTicked: hasTicked
            )
        }
    }
}

/// `own_question` holds it as JSON.
extension Question: PostgresCodable {}

/// `fits` holds it as JSON: every badge that fits an entry, and the food that does, if it is one.
struct WhatFits: Encodable, PostgresEncodable {
    var foods: [String: String?]

    func encode(to encoder: any Encoder) throws {
        try foods.encode(to: encoder)
    }
}
