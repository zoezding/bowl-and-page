import API
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// Settings of someone who is signed in. Taking everything along, and deleting it, is in `LeavingTests`.
/// Most of these need a real PostgreSQL.
@Suite
struct SettingsTests {
    private let logger = Logger(label: "settings-tests")
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")

    // MARK: Badges back on

    @Test
    func turnedBackOnTheNextEntryBringsABadge() async throws {
        try await withMember { diary, browser in
            let reader = StandIn { words in
                var reading = EntryReading.nothing
                if words == "Barely ate" { reading.safety = .restricting }
                return reading
            }
            let sorter = try EntrySorter.forTests(
                diary.postgres, reader: reader, pickBadge: { _ in .init(badge: "iron", food: nil) })
            func write(_ words: String) async throws {
                let writing = Writing(words: words, browser: browser)
                _ = try await diary.save(writing, at: .now)
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            func change(_ badges: SettingsChange.Badges) async throws -> Date? {
                try await diary.settings(in: browser, changing: .init(badges: badges), at: .now)?.badgesStoppedAt
            }
            func badges() async throws -> [String?] {
                try await diary.days(in: browser, at: .now)?.days[0].entries.map { $0.badge?.id } ?? []
            }

            try await write("Barely ate")
            try await write("Toast")
            let settings = try await diary.settings(in: browser, changing: .init(), at: .now)
            let since = try #require(settings?.badgesStoppedAt)
            #expect(try await change(.turnOn) == nil)
            try await write("Beef")
            // What they wrote in between stays as it is.
            #expect(try await badges() == [nil, nil, "iron"])

            #expect(try await change(.stopAgain(since: since)) == since)
            try await write("Tea")
            #expect(try await badges() == [nil, nil, "iron", nil])
            // Nobody can stop them from a day that hasn't come yet.
            #expect(try #require(await change(.stopAgain(since: .distantFuture))) <= .now)
        }
    }

    /// Someone on trial has no Settings, so only the others read about it there.
    @Test
    func theMessageSaysSettingsAndGoesOnceTheyTurnBadgesOn() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            browser.session = try await browser.write("Beef", id: entry, start: Start(), in: client).session
            try await bring("iron", to: entry, config: config)
            try await run("UPDATE entries SET safety = 'restricting', sorted_at = now()", config: config)
            try await run("UPDATE users SET badges_stopped_at = '2026-12-24T12:00:00Z'", config: config)
            func today() async throws -> DiaryDay { try #require(try await browser.days(in: client)?.first) }
            #expect(try await today().stopped?.contains("Settings") == false)

            _ = try await browser.signIn(as: ming, at: google, in: client)
            let stopped = try await today()
            #expect(stopped.stopped?.hasSuffix("you can turn them back on in Settings.") == true)
            #expect(stopped.entries.map(\.help) == [stopped.stopped])
            #expect(stopped.entries.map(\.badge?.id) == [nil])
            #expect(try await settings(of: browser, in: client)?.pausedSince == "2026-12-24T12:00:00Z")

            let on = try await change(#"{"badgesOn": true}"#, by: browser, in: client)
            #expect(on?.pausedSince == nil)
            #expect(try await today().stopped == nil)
            #expect(try await today().entries.map(\.help) == [nil])
            #expect(try await today().entries.map(\.badge?.id) == ["iron"])

            let undone = try await change(#"{"pausedSince": "2026-12-24T12:00:00Z"}"#, by: browser, in: client)
            #expect(undone?.pausedSince == "2026-12-24T12:00:00Z")
            #expect(try await today() == stopped)
        }
    }

    // MARK: What we remember

    @Test
    func whatTheyForgetIsGoneFromEveryEntry() async throws {
        #expect(Components.Schemas.HealthNote.allCases.map(\.rawValue) == EntryReading.HealthNote.allCases.map(\.rawValue))
        try await withMember { diary, mings in
            let another = InviteCode()
            try await diary.postgres.save(Invite(name: "Lin"), under: another, logger: logger)
            let lins = try await signIn(lin, with: another, in: diary)
            let sorter = try EntrySorter.forTests(
                diary.postgres,
                reader: StandIn { _ in
                    var reading = EntryReading.nothing
                    reading.healthNotes = [.pregnancy, .allergy]
                    return reading
                })
            for browser in [mings, mings, lins] {
                let writing = Writing(words: "Peanuts", browser: browser, tickedIn: .gmt)
                _ = try await diary.save(writing, at: .now)
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            let forget = SettingsChange(forget: .pregnancy)
            #expect(try await diary.settings(in: mings, changing: forget, at: .now)?.healthNotes == [.allergy])
            #expect(try await diary.days(in: mings, at: .now)?.healthNotes == [.allergy])
            #expect(try await diary.days(in: lins, at: .now)?.healthNotes == [.pregnancy, .allergy])
        }
    }

    // MARK: Time zone and mealtimes

    /// They fly from Tokyo to Toronto, where it is still the day before.
    @Test
    func theNextEntryCountsInTheNewTimeZone() async throws {
        try await withMember(in: "Asia/Tokyo", firstEntryAt: "2026-12-28T00:30:00Z") { diary, browser in
            let landing = try Date("2026-12-28T00:40:00Z", strategy: .iso8601)
            let change = SettingsChange(timeZone: TimeZone(identifier: "America/Toronto"))
            let settings = try await diary.settings(in: browser, changing: change, at: landing)
            #expect(settings?.timeZone?.identifier == "America/Toronto")
            _ = try await diary.save(Writing(words: "Toast", browser: browser), at: landing)

            func days(at moment: Date) async throws -> [String] {
                try await diary.days(in: browser, at: moment)?.days.map { day in
                    "\(day.date): " + day.entries.map { "\($0.words) \($0.time)" }.joined(separator: ", ")
                } ?? []
            }
            // The first one is from tomorrow here. It doesn't disappear until then.
            let thatDay = try await days(at: landing)
            #expect(thatDay == ["2026-12-27: Tea 9:30, Toast 19:40"])
            let nextDay = try await days(at: landing + 24 * 60 * 60)
            #expect(nextDay == ["2026-12-28: Tea 9:30", "2026-12-27: Toast 19:40"])
        }
    }

    @Test
    func lunchIsWhenTheyUsuallyHaveIt() async throws {
        try await withMember { diary, browser in
            let evening = try Date("2026-12-26T20:00:00Z", strategy: .iso8601)
            let reader = StandIn { _ in
                var reading = EntryReading.nothing
                let lunch = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .lunch)
                reading.meals = [.init(dish: "ramen", dishIsPlural: false, time: lunch, foods: [])]
                return reading
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, now: { evening + 1 })
            var change = SettingsChange()
            for expected in ["12:00", "13:30"] {
                let writing = Writing(words: "Lunch: ramen", browser: browser)
                _ = try await diary.save(writing, at: evening)
                _ = try await diary.settings(in: browser, changing: change, at: evening)
                #expect(await sorter.processEntry(writing.id) == .saved)
                let eaten = try await diary.postgres.query(
                    "SELECT to_char(eaten_at AT TIME ZONE 'GMT', 'HH24:MI') FROM meals WHERE entry_id = \(writing.id)",
                    logger: logger
                ).collect().map { try $0.decode(String.self) }
                #expect(eaten == [expected])
                change.mealtimes = Mealtimes(breakfast: 7 * 60, lunch: 13 * 60 + 30, dinner: 19 * 60)
            }
            #expect(try await diary.settings(in: browser, changing: .init(), at: .now)?.mealtimes == change.mealtimes)
        }
    }

    // MARK: Through the API

    /// The name tag is on that page, and the day is on the edge of the cover.
    @Test
    func aDiaryBeginsOnItsFirstPage() async throws {
        try await withDiary { diary, code in
            let browser = try await signIn(ming, with: code, in: diary)
            let noon = try Date("2026-12-22T12:00:00Z", strategy: .iso8601)
            func begunOn() async throws -> String? {
                let settings = try await diary.settings(in: browser, changing: .init(), at: noon)
                let days = try await diary.days(in: browser, at: noon)?.days
                // Without an entry, today is the first page.
                #expect(days?.filter(\.isFirst).map(\.date) == [settings?.begunOn ?? "2026-12-22"])
                return settings?.begunOn
            }
            #expect(try await begunOn() == nil)

            let pizza = Writing(words: "Pizza last night", browser: browser, tickedIn: .gmt)
            let toast = Writing(words: "Toast", browser: browser)
            for writing in [pizza, toast] { _ = try await diary.save(writing, at: noon) }
            #expect(try await begunOn() == "2026-12-22")

            let reader = StandIn { _ in
                var reading = EntryReading.nothing
                let time = EntryReading.Time(day: .yesterday, clock: "21:00", half: .notSaid, part: .notSaid)
                reading.meals = [.init(dish: "pizza", dishIsPlural: false, time: time, foods: [])]
                return reading
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            #expect(await sorter.processEntry(pizza.id) == .saved)
            #expect(try await begunOn() == "2026-12-21")
            #expect(try await diary.undo(pizza.id, in: browser, at: noon))
            #expect(try await begunOn() == "2026-12-22")

            // It isn't 23:30 yet, so that was last night too.
            let atNight = EntryChange(time: .init(day: "2026-12-22", minutes: 23 * 60 + 30))
            #expect(try await diary.edit(toast.id, making: atNight, in: browser, at: noon) != nil)
            #expect(try await begunOn() == "2026-12-21")
        }
    }

    @Test
    func onlyWhatIsInTheBodyChanges() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await browser.signIn(as: ming, at: google, in: client)
            // Their time zone comes with their first entry.
            let usual = SettingsAnswer.Mealtimes(breakfast: "08:00", lunch: "12:00", dinner: "18:00")
            var expected = SettingsAnswer(email: "ming@example.com", entries: 0, mealtimes: usual, remembered: [])
            #expect(try await settings(of: browser, in: client) == expected)
            _ = try await browser.write("Toast", start: Start(), in: client)
            let today = try await browser.days(in: client)?.first
            #expect(today?.isFirst == true)
            expected.begunOn = today?.date
            expected.entries = 1
            expected.timeZone = "America/Toronto"
            #expect(try await settings(of: browser, in: client) == expected)

            for nonsense in [
                #"{"timeZone": "Moon/Base"}"#, #"{"forget": "a cold"}"#, "[]",
                #"{"mealtimes": {"breakfast": "8", "lunch": "12:00", "dinner": "18:00"}}"#,
                #"{"mealtimes": {"breakfast": "08:00", "lunch": "24:00", "dinner": "18:00"}}"#,
            ] {
                let reply = try await browser.ask(.patch, "/api/settings", body: nonsense, in: client)
                #expect(reply.status == .badRequest, "\(nonsense)")
            }
            #expect(try await change("{}", by: browser, in: client) == expected)

            let late = #"{"mealtimes": {"breakfast": "09:05", "lunch": "13:30", "dinner": "21:00"}}"#
            expected.mealtimes = .init(breakfast: "09:05", lunch: "13:30", dinner: "21:00")
            #expect(try await change(late, by: browser, in: client) == expected)
            expected.timeZone = "Europe/London"
            #expect(try await change(#"{"timeZone": "Europe/London"}"#, by: browser, in: client) == expected)
            #expect(try await settings(of: browser, in: client) == expected)
        }
    }

    @Test
    func nobodyElseIsChanged() async throws {
        try await withGoogle { client, config, google in
            var browsers: [Browser] = []
            for account in [ming, lin] {
                var browser = Browser(invite: try await newCode(["A friend"], config: config))
                _ = try await browser.signIn(as: account, at: google, in: client)
                _ = try await browser.write("Toast", start: Start(), in: client)
                browsers.append(browser)
            }
            try await run("INSERT INTO health_notes SELECT id, 'pregnancy' FROM entries", config: config)
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            // Ming began long before Lin.
            try await run(
                """
                UPDATE entries SET day = '2026-12-01'
                WHERE user_id = (SELECT id FROM users WHERE google_id = \(ming.id))
                """,
                config: config)
            let before = try await settings(of: browsers[1], in: client)
            #expect(try await settings(of: browsers[0], in: client)?.begunOn == "2026-12-01")
            #expect(try await browsers[1].days(in: client)?.first?.date == before?.begunOn)
            let everything = """
                {"timeZone": "Europe/London", "forget": "pregnancy", "badgesOn": true,
                 "mealtimes": {"breakfast": "09:05", "lunch": "13:30", "dinner": "21:00"}}
                """
            let after = try await change(everything, by: browsers[0], in: client)
            #expect(after?.remembered == [] && after?.pausedSince == nil && after?.timeZone == "Europe/London")
            #expect(before?.remembered == ["pregnancy"] && before?.pausedSince != nil)
            #expect(try await settings(of: browsers[1], in: client) == before)
        }
    }

    // MARK: What the bot asks

    @Test
    func theQuestionsOfTheBotAreThereOnceItIsConnected() async throws {
        try await withFriendsBot { site in
            let ming = try await site.member(ming, "Ming"), lin = try await site.member(lin, "Lin", in: 8)
            func questions(of browser: Browser, _ body: String = "{}") async throws -> SettingsAnswer.Questions? {
                try await change(body, by: browser, in: site.client)?.questions
            }
            let on = #"{"questions": {"atMealtimes": true, "meals": ["dinner", "breakfast"], "afterMeals": false}}"#
            #expect(try await questions(of: ming, on) == nil)
            #expect(try await count("telegram_links", config: site.config) == 1)

            let all = ["breakfast", "lunch", "dinner"]
            #expect(try await questions(of: lin) == .init(atMealtimes: false, meals: all, afterMeals: false))
            let two = SettingsAnswer.Questions(atMealtimes: true, meals: ["breakfast", "dinner"], afterMeals: false)
            #expect(try await questions(of: lin, on) == two)
            #expect(try await questions(of: lin) == two)
            // Off, it still knows which meals.
            let off = #"{"questions": {"atMealtimes": false, "meals": ["dinner"], "afterMeals": true}}"#
            let other = SettingsAnswer.Questions(atMealtimes: false, meals: ["dinner"], afterMeals: true)
            #expect(try await questions(of: lin, off) == other)
            #expect(try await questions(of: lin) == other)
            for wrong in [
                #"{"atMealtimes": true, "afterMeals": true}"#, #"{"atMealtimes": true, "meals": []}"#,
                #"{"atMealtimes": true, "meals": ["brunch"], "afterMeals": true}"#,
            ] {
                let reply = try await lin.ask(.patch, "/api/settings", body: #"{"questions": \#(wrong)}"#, in: site.client)
                #expect(reply.status == .badRequest)
            }
        }
    }

    // MARK: Helpers

    private struct SettingsAnswer: Decodable, Equatable {
        struct Mealtimes: Decodable, Equatable {
            var breakfast: String
            var lunch: String
            var dinner: String
        }
        struct Questions: Decodable, Equatable {
            var atMealtimes: Bool
            var meals: [String]
            var afterMeals: Bool
        }
        var email: String?
        var entries: Int
        var begunOn: String?
        var timeZone: String?
        var mealtimes: Mealtimes
        var remembered: [String]
        var pausedSince: String?
        var questions: Questions?
    }

    private func settings(
        of browser: Browser, in client: any TestClientProtocol
    ) async throws -> SettingsAnswer? {
        try answer(await browser.ask(.get, "/api/settings", in: client))
    }

    private func change(
        _ body: String, by browser: Browser, in client: any TestClientProtocol
    ) async throws -> SettingsAnswer? {
        try answer(await browser.ask(.patch, "/api/settings", body: body, in: client))
    }

    private func answer(_ reply: Reply) throws -> SettingsAnswer {
        #expect(reply.status == .ok)
        return try JSONDecoder().decode(SettingsAnswer.self, from: Data(reply.text.utf8))
    }

    /// Ming is signed in, and has written something before if `firstEntryAt` says when.
    private func withMember(
        in zone: String = "GMT", firstEntryAt: String = "2026-12-20T09:00:00Z",
        _ test: (DatabaseDiary, SessionToken) async throws -> Void
    ) async throws {
        try await withDiary { diary, code in
            let browser = try await signIn(ming, with: code, in: diary)
            let tea = Writing(words: "Tea", browser: browser, tickedIn: TimeZone(identifier: zone))
            _ = try await diary.save(tea, at: Date(firstEntryAt, strategy: .iso8601))
            try await test(diary, browser)
        }
    }

    private func signIn(
        _ account: GoogleAccount, with code: InviteCode, in diary: DatabaseDiary
    ) async throws -> SessionToken {
        guard case .signedIn(let browser, _) = try await diary.signIn(account, in: nil, with: code, at: .now)
        else { throw NotSignedIn() }
        return browser
    }

    private struct NotSignedIn: Error {}
}
