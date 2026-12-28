import API
import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// Three entries without an account. Most of these need a real PostgreSQL.
@Suite
struct DiaryTests {
    private let logger = Logger(label: "diary-tests")

    // MARK: Before the first entry

    @Test
    func nothingIsSavedBeforeTheTwoTicks() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            for start in [nil, Start(adult: false), Start(ai: false)] {
                let reply = try await ming.write("Oatmeal with walnuts", start: start, in: client)
                #expect(reply.status == .forbidden)
                #expect(reply.text == #"{"why":"ticks_missing"}"#)
                #expect(reply.cookie == nil)
            }
            let session = try await ming.session(in: client)
            #expect(session.who == "guest" && session.left == 3)
            #expect(try await count("users", config: config) == 0)
        }
    }

    /// Someone who lives somewhere else sends nothing. If something came without an answer, or with another
    /// country, nothing of it would stay.
    @Test
    func onceItIsOpenTheySayWhereTheyLive() async throws {
        try await withSite(isOpen: true) { client, config in
            let code = try await newCode(["Ming"], config: config)
            #expect(try await Browser(invite: code).session(in: client).isOpen == true)
            for (country, status) in [(nil, HTTPResponse.Status.forbidden), ("france", .badRequest), ("", .badRequest)] {
                let reply = try await Browser(invite: code).write("Oatmeal", start: Start(livesIn: country), in: client)
                #expect(reply.status == status && reply.cookie == nil)
                #expect(!reply.text.contains("Oatmeal") && !reply.text.contains("france"))
            }
            #expect(try await count("users", config: config) == 0)
            #expect(try await count("sessions", config: config) == 0)

            var ming = Browser(invite: code)
            let written = try await ming.write("Oatmeal", start: Start(livesIn: "united_states"), in: client)
            #expect(written.status == .ok)
            // They say it once, and we don't write it down.
            ming.session = written.session
            #expect(try await ming.write("Toast", in: client).status == .ok)
            #expect(try await !everyRow(of: "users", config: config).contains("states"))
        }
    }

    @Test
    func untilItIsOpenNobodyIsAsked() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            #expect(try await ming.session(in: client).isOpen == nil)
            #expect(try await ming.write("Oatmeal", start: Start(), in: client).status == .ok)
        }
    }

    /// The two ticks for our bot go the same way.
    @Test
    func bothTicksAndACountry() throws {
        var handlers = try Handlers.forTests()
        func isEnough(_ adult: Bool, _ ai: Bool, _ country: Components.Schemas.Country?) -> Bool {
            handlers.tickedIn(.init(adult: adult, ai: ai, timeZone: "America/Toronto", livesIn: country)) != nil
        }
        #expect(isEnough(true, true, nil))
        handlers.isOpen = true
        #expect(isEnough(true, true, .canada) && isEnough(true, true, .unitedStates))
        #expect(!isEnough(true, true, nil) && !isEnough(false, true, .canada) && !isEnough(true, false, .canada))
        #expect(handlers.tickedIn(nil) == nil)
    }

    @Test
    func withoutAnInviteNobodyCanWrite() async throws {
        try await withSite { client, _ in
            for invite in [nil, InviteCode().text] {
                let reply = try await Browser(invite: invite).write("Oatmeal", start: Start(), in: client)
                #expect(reply.status == .forbidden)
                #expect(reply.text == #"{"why":"no_invite"}"#)
            }
        }
    }

    @Test
    func aTakenSeatIsNoPlaceToWrite() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
                try await postgres.query(
                    "INSERT INTO users (invite_id, google_id, time_zone) SELECT id, '1', 'GMT' FROM invites",
                    logger: logger
                )
            }
            let reply = try await ming.write("Oatmeal", start: Start(), in: client)
            #expect(reply.status == .forbidden)
            #expect(reply.text == #"{"why":"seat_taken"}"#)
        }
    }

    /// So nobody can write in a friend's diary from another site.
    @Test
    func onlyOurOwnPagesCanWrite() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            let others: [HTTPFields] = [
                [:],
                [.origin: "https://zebra.test"],
                [.origin: "null"],
                [.origin: "https://bowlandpage.test", .init("Sec-Fetch-Site")!: "cross-site"],
                [.origin: "https://bowlandpage.test", .init("Sec-Fetch-Site")!: "same-site"],
            ]
            for page in others {
                let reply = try await ming.write("Oatmeal", start: Start(), from: page, in: client)
                #expect(reply.status == .forbidden)
                #expect(reply.text.isEmpty)
            }
            #expect(try await count("entries", config: config) == 0)

            // Vite's own address, on our own computers, and then an older browser.
            let ours: [HTTPFields] = [
                [.origin: "http://localhost:5173", .init("Sec-Fetch-Site")!: "same-origin"],
                [.origin: "https://bowlandpage.test"],
            ]
            for page in ours {
                let reply = try await ming.write("Oatmeal", start: Start(), from: page, in: client)
                #expect(reply.status == .ok)
            }
        }
    }

    // MARK: Writing

    @Test
    func theFirstEntryOpensADiary() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let reply = try await ming.write("Oatmeal with walnuts", start: Start(), in: client)
            #expect(reply.status == .ok)
            #expect(reply.written?.left == 2)

            let cookie = try #require(reply.cookie)
            let parts = Set(cookie.split(separator: "; ").dropFirst().map(String.init))
            #expect(parts == ["Max-Age=2592000", "Path=/", "Secure", "HttpOnly", "SameSite=Lax"])
            ming.session = reply.session

            let session = try await ming.session(in: client)
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let inSevenDays = day(of: .now.addingTimeInterval(7 * 24 * 60 * 60), in: toronto)
            #expect(session == Session(who: "trial", left: 2, keptUntil: inSevenDays))

            // From now on the ticks are done.
            #expect(try await ming.write("Coffee", in: client).written?.left == 1)
            let days = try #require(try await ming.days(in: client))
            #expect(days.map(\.date) == [day(of: .now, in: toronto)])
            #expect(days[0].entries.map(\.words) == ["Oatmeal with walnuts", "Coffee"])
        }
    }

    @Test
    func pressingTwiceSavesOneEntry() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let id = UUID()
            // The first answer got lost, so the browser doesn't have the cookie yet.
            _ = try await ming.write("Oatmeal", id: id, start: Start(), in: client)
            let again = try await ming.write("Oatmeal", id: id, start: Start(), in: client)
            #expect(again.status == .ok)
            #expect(again.written?.left == 2)
            ming.session = again.session

            let third = try await ming.write("Oatmeal", id: id, in: client)
            #expect(third.status == .ok)
            #expect(third.written?.left == 2)
            #expect(third.cookie == nil)

            // Other words with the same id would be lost without a sign, so they are refused.
            #expect(try await ming.write("Toast", id: id, in: client).status == .badRequest)

            let days = try #require(try await ming.days(in: client))
            #expect(days.flatMap(\.entries).map(\.words) == ["Oatmeal"])
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func pressingTwiceAtTheSameMomentSavesOneEntry() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            let id = UUID()
            let replies = try await together(5) { _ in
                try await ming.write("Oatmeal", id: id, start: Start(), in: client)
            }
            // The last one gets the result. The others hear that it's still being sorted, or done.
            #expect(replies.allSatisfy { [.ok, .accepted].contains($0.status) && $0.written?.left == 2 })
            #expect(try await count("entries", config: config) == 1)
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func aFourthEntryIsRefused() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Oatmeal", start: Start(), in: client).session

            // Two are left, and five arrive together.
            let writer = ming
            let replies = try await together(5) { number in
                try await writer.write("Coffee \(number)", in: client)
            }
            #expect(replies.count { $0.status == .ok } == 2)
            let refused = replies.filter { $0.status != .ok }
            #expect(refused.allSatisfy { $0.status == .conflict && $0.text == #"{"why":"trial_full"}"# })
            #expect(try await count("entries", config: config) == 3)
            #expect(try await ming.session(in: client).left == 0)
        }
    }

    /// The same link on a second phone.
    @Test
    func oneInviteHasThreeEntriesInAllBrowsersTogether() async throws {
        try await withSite { client, config in
            let code = try await newCode(["Ming"], config: config)
            var phone = Browser(invite: code)
            phone.session = try await phone.write("Oatmeal", start: Start(), in: client).session
            _ = try await phone.write("Coffee", in: client)

            var computer = Browser(invite: code)
            #expect(try await computer.session(in: client).left == 1)
            #expect(try await computer.days(in: client) == nil)
            computer.session = try await computer.write("Ramen", start: Start(), in: client).session
            let days = try #require(try await computer.days(in: client))
            #expect(days.flatMap(\.entries).map(\.words) == ["Ramen"])

            let full = try await Browser(invite: code).write("Toast", start: Start(), in: client)
            #expect(full.status == .conflict)
            #expect(try await phone.session(in: client).left == 0)
        }
    }

    @Test
    func anotherPersonsEntryStaysTheirs() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            var lin = Browser(invite: try await newCode(["Lin"], config: config))
            let id = UUID()
            _ = try await ming.write("Oatmeal", id: id, start: Start(), in: client)

            // The same words don't open Ming's diary either.
            for words in ["Toast", "Toast", "Oatmeal"] {
                let reply = try await lin.write(words, id: id, start: Start(), in: client)
                #expect(reply.status == .badRequest)
                #expect(reply.cookie == nil && reply.text.isEmpty)
            }
            lin.session = try await lin.write("Toast", start: Start(), in: client).session
            let days = try #require(try await lin.days(in: client))
            #expect(days.flatMap(\.entries).map(\.words) == ["Toast"])
        }
    }

    @Test
    func whatCannotBeAnEntryIsRefused() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            #expect(try await ming.write(" \n ", start: Start(), in: client).status == .badRequest)

            // An emoji counts as two, the way a browser counts.
            let long = try await ming.write(String(repeating: "🍜", count: 250) + "!", start: Start(), in: client)
            #expect(long.status == .unprocessableContent)
            #expect(long.text == #"{"why":"too_long"}"#)

            let longest = String(repeating: "🍜", count: 250)
            #expect(try await ming.write(longest, start: Start(), in: client).status == .ok)
        }
    }

    // MARK: Days

    /// 23:30 and 00:15 in Toronto, which is one day in London.
    @Test
    func aDayEndsAtMidnightWhereTheyAre() async throws {
        try await withDiary { diary, invite in
            let toronto = try #require(TimeZone(identifier: "America/Toronto"))
            let evening = try Date("2026-12-28T04:30:00Z", strategy: .iso8601)
            let night = try Date("2026-12-28T05:15:00Z", strategy: .iso8601)

            let soup = Writing(words: "Soup", invite: invite, tickedIn: toronto)
            let browser = try newBrowser(await diary.save(soup, at: evening))
            _ = try await diary.save(Writing(words: "Toast", browser: browser), at: night)

            let days = try #require(try await diary.days(in: browser, at: night)?.days)
            #expect(days.map(\.date) == ["2026-12-28", "2026-12-27"])
            #expect(days.map { $0.entries.map(\.words) } == [["Toast"], ["Soup"]])
            #expect(days.map { $0.entries.map(\.time) } == [["0:15"], ["23:30"]])
        }
    }

    @Test
    func todayAndTheLastThreeDaysWithEntries() async throws {
        try await withDiary { diary, invite in
            let start = try Date("2026-12-20T12:00:00Z", strategy: .iso8601)
            func noon(_ day: Int) -> Date { start.addingTimeInterval(Double(day) * 24 * 60 * 60) }

            let first = Writing(words: "Day 0", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: noon(0)))
            for day in [1, 2, 4] {
                _ = try await diary.save(Writing(words: "Day \(day)", browser: browser), at: noon(day))
            }
            // Today is there even when nothing is on it.
            let empty = try #require(try await diary.days(in: browser, at: noon(5))?.days)
            #expect(empty.map(\.date) == ["2026-12-25", "2026-12-24", "2026-12-22", "2026-12-21"])
            #expect(empty[0].entries.isEmpty)
            // Their first day isn't one of them any more, but it was the day before.
            #expect(empty.map(\.isFirst) == [false, false, false, false])
            let before = try #require(try await diary.days(in: browser, at: noon(4))?.days)
            #expect(before.map(\.isFirst) == [false, false, false, true])

            _ = try await diary.save(Writing(words: "Day 5", browser: browser), at: noon(5))
            let full = try #require(try await diary.days(in: browser, at: noon(5))?.days)
            #expect(full.map { $0.entries.map(\.words) } == [["Day 5"], ["Day 4"], ["Day 2"], ["Day 1"]])
        }
    }

    /// Any day with entries has an address, also one that isn't among the last three.
    @Test
    func oneDayFurtherBack() async throws {
        try await withDiary { diary, invite in
            let start = try Date("2026-12-20T12:00:00Z", strategy: .iso8601)
            func noon(_ day: Int) -> Date { start.addingTimeInterval(Double(day) * 24 * 60 * 60) }

            let first = Writing(words: "Day 0", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(first, at: noon(0)))
            for day in [1, 2, 4] {
                _ = try await diary.save(Writing(words: "Day \(day)", browser: browser), at: noon(day))
            }
            _ = try await diary.save(Writing(words: "And tea", browser: browser), at: noon(0).addingTimeInterval(60))

            let latest = try #require(try await diary.days(in: browser, at: noon(5)))
            for day in latest.days.dropFirst() {
                #expect(try await diary.oneDay(day.date, in: browser, at: noon(5))?.days == [day])
            }
            #expect(!latest.days.map(\.date).contains("2026-12-20"))
            let oldest = try #require(try await diary.oneDay("2026-12-20", in: browser, at: noon(5))?.days)
            #expect(oldest.map(\.date) == ["2026-12-20"] && oldest[0].isFirst)
            #expect(oldest[0].entries.map(\.words) == ["Day 0", "And tea"])

            // Nothing was written on these, and today is still empty.
            for date in ["2026-12-19", "2026-12-23", "2026-12-25", "2027-06-01"] {
                #expect(try await diary.oneDay(date, in: browser, at: noon(5)) == nil)
            }
            // Someone else on the same invite.
            let toast = Writing(words: "Toast", invite: invite, tickedIn: .gmt)
            let friend = try newBrowser(await diary.save(toast, at: noon(5)))
            #expect(try await diary.oneDay("2026-12-20", in: friend, at: noon(5)) == nil)
        }
    }

    @Test
    func anAddressWithoutADayFindsNothing() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Oatmeal", start: Start(), in: client).session
            let today = try #require(try await ming.days(in: client)?.first)

            let reply = try await ming.ask(.get, "/api/days/\(today.date)", in: client)
            #expect(reply.status == .ok && reply.cacheControl == "private, no-store")
            #expect(try JSONDecoder().decode(DiaryDay.self, from: Data(reply.text.utf8)) == today)
            for date in ["2026-02-30", "2026-1-1", "yesterday", "2026-12-24'--"] {
                let address = date.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
                #expect(try await ming.ask(.get, "/api/days/\(address)", in: client).status == .notFound, "\(date)")
            }
            #expect(try await Browser().ask(.get, "/api/days/\(today.date)", in: client).status == .notFound)
        }
    }

    /// Written at 13:00 in Toronto, in this order.
    @Test
    func anEntryIsOnTheDayOfItsMeals() async throws {
        @Sendable func meal(
            _ dish: String, _ day: EntryReading.Time.Day, _ clock: String, foods: [String] = []
        ) -> EntryReading.Meal {
            .init(
                dish: dish, dishIsPlural: false,
                time: .init(day: day, clock: clock, half: .notSaid, part: .notSaid),
                foods: foods.map { .init(words: "Pizza", food: $0) }
            )
        }
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            switch words {
            case "Soup": reading.meals = [meal("soup", .notSaid, "")]
            case "Dinner at 7, dizzy":
                reading.meals = [meal("dinner", .notSaid, "7:00")]
                reading.meals[0].time.part = .dinner
                reading.safety = .dizzyOrShaky
            case "Pizza last night, tea at 10":
                let pizza = meal("pizza", .yesterday, "21:00", foods: ["pizza", "unknown", "tomato"])
                let toast = meal("toast", .today, "8:00", foods: ["bread"])
                reading.meals = [pizza, meal("tea", .notSaid, "10:00", foods: ["tea"]), toast]
            default:
                let time = EntryReading.Time(day: .yesterday, clock: "", half: .notSaid, part: .evening)
                reading.feelings = [.init(words: "", kind: .stressed, meal: 0, time: time)]
            }
            return reading
        }
        try await withDiary { diary, invite in
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            let start = try Date("2026-12-22T18:00:00Z", strategy: .iso8601)
            var browser: SessionToken?
            func write(_ words: String, minute: Double) async throws -> UUID {
                let writing = Writing(
                    words: words, browser: browser, invite: invite, tickedIn: TimeZone(identifier: "America/Toronto")
                )
                let saved = try await diary.save(writing, at: start + minute * 60)
                browser = try browser ?? newBrowser(saved)
                return writing.id
            }
            func days(at moment: Date) async throws -> [String] {
                try await diary.days(in: try #require(browser), at: moment)?.days.map { day in
                    "\(day.date): " + day.entries.map { "\($0.words) \($0.time)" }.joined(separator: ", ")
                } ?? []
            }

            let soup = try await write("Soup", minute: 0)
            let dinner = try await write("Dinner at 7, dizzy", minute: 1)
            let pizza = try await write("Pizza last night, tea at 10", minute: 2)
            let feeling = try await write("Bad evening yesterday", minute: 3)
            // Until Claude has sorted them, they are where they were written.
            let before = try await days(at: start + 180)
            #expect(
                before == [
                    "2026-12-22: Soup 13:00, Dinner at 7, dizzy 13:01, Pizza last night, tea at 10 13:02, "
                        + "Bad evening yesterday 13:03"
                ])

            for id in [soup, dinner, pizza, feeling] { #expect(await sorter.processEntry(id) == .saved) }
            let after = try await days(at: start + 180)
            #expect(
                after == [
                    "2026-12-22: Pizza last night, tea at 10 8:00, Soup 13:00",
                    "2026-12-21: Bad evening yesterday 18:00, Dinner at 7, dizzy 19:00, "
                        + "Pizza last night, tea at 10 21:00",
                ])

            // Each day only has its own foods, in the order they stand in the sentence. The tea came after the pizza.
            let foods = try await diary.days(in: try #require(browser), at: start + 180)?.days.map { day in
                day.entries.first { $0.id == pizza }?.foods
            }
            #expect(foods == [["bread"], ["pizza", "tomato", "tea"]])

            // Its message is from today, although the dinner is not.
            func isFromToday(at moment: Date) async throws -> Bool? {
                let entries = try await diary.days(in: try #require(browser), at: moment)?.days.flatMap(\.entries)
                return entries?.first { $0.id == dinner }?.isFromToday
            }
            #expect(try await isFromToday(at: start + 180) == true)
            #expect(try await isFromToday(at: start + 24 * 60 * 60) == false)
        }
    }

    @Test
    func afterSevenDaysTheLinkStartsOver() async throws {
        try await withDiary { diary, invite in
            let start = Date.now
            let almost = start.addingTimeInterval(7 * 24 * 60 * 60 - 60)
            let after = start.addingTimeInterval(7 * 24 * 60 * 60 + 60)

            let soup = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            let browser = try newBrowser(await diary.save(soup, at: start))
            #expect(try await diary.owner(in: browser, at: almost) != nil)

            #expect(try await diary.owner(in: browser, at: after) == nil)
            #expect(try await diary.days(in: browser, at: after) == nil)
            let limit = diary.trialEntries
            #expect(try await diary.left(with: invite, at: after) == limit)

            // The old cookie is still there, and the two ticks are needed again.
            var toast = Writing(words: "Toast", browser: browser, invite: invite)
            #expect(try await diary.save(toast, at: after) == .refused(.ticksMissing))
            toast.tickedIn = .gmt
            let again = try newBrowser(await diary.save(toast, at: after))
            let days = try #require(try await diary.days(in: again, at: after)?.days)
            #expect(days.flatMap(\.entries).map(\.words) == ["Toast"])
        }
    }

    // MARK: Safety

    @Test
    func theMessagesThatCannotWait() throws {
        let safety = try SafetyMessages(folder: contentFolder)
        for message in [safety.emergency, safety.crisis] {
            for words in message.shouldMatch {
                #expect(safety.message(for: safety.look(at: words)) == message.reply, "\(words)")
            }
            for words in message.shouldNotMatch {
                #expect(safety.look(at: words) == .allClear, "\(words)")
            }
            #expect(message.phrases.allSatisfy { $0 == $0.lowercased() && !$0.contains("’") })
        }
        #expect(safety.look(at: "I want to die and I can't breathe") == .emergency)
    }

    @Test
    func anEmergencyIsSavedToo() async throws {
        try await withSite { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Ate peanuts, can’t breathe", start: Start(), in: client).session
            let entries = try #require(try await ming.days(in: client)?.first?.entries)
            #expect(entries.map(\.help) == ["Call 911 or your local emergency number now."])
        }
    }

    // MARK: Privacy

    /// Neither when it works nor when the database breaks, with the log as detailed as it gets.
    @Test
    func whatTheyWroteNeverReachesTheLog() async throws {
        let sentence = "zebra soup under a purple moon"
        let log = Log()
        try await withEmptyDatabase { name in
            var configuration = try testDatabase()
            configuration.database = name
            let quiet = databaseLogger(log.logger)
            let postgres = PostgresClient(configuration: configuration, backgroundLogger: quiet)
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask { await postgres.run() }
                defer { group.cancelAll() }
                try await setUpTables(in: postgres, logger: quiet)
                let code = InviteCode()
                try await postgres.save(Invite(name: "Ming"), under: code, logger: quiet)

                var handlers = try Handlers.forTests()
                handlers.diary = DatabaseDiary(
                    postgres: postgres, logger: quiet, table: handlers.questions.table,
                    hidden: HiddenBadges(book: handlers.book), trialEntries: 3)
                // Claude's own message may quote the entry too.
                let reader = StandIn { throw ReadingError.refusedRequest(status: 400, message: "Odd: \($0)") }
                let sorter = try EntrySorter.forTests(postgres, reader: reader, logger: quiet)
                handlers.sortEntry = { await sorter.processEntry($0, mayDelete: $1) }
                let app = Application(router: try buildRouter(handlers: handlers), logger: log.logger)
                try await app.test(.live) { client in
                    var ming = Browser(invite: code.text)
                    let reply = try await ming.write(sentence, start: Start(), in: client)
                    #expect(reply.status == .accepted)
                    ming.session = reply.session
                    #expect(try await ming.days(in: client)?.first?.entries.first?.words == sentence)
                    #expect(!log.text.contains(ming.session ?? ""))

                    // PostgreSQL's own error quotes the whole row.
                    try await postgres.query("ALTER TABLE entries ADD CHECK (day IS NULL) NOT VALID", logger: quiet)
                    let failed = try await ming.write(sentence, in: client)
                    #expect(failed.status == .internalServerError)
                    #expect(failed.text.isEmpty)
                }
            }
        }
        #expect(!log.text.contains("zebra"))
        // The log itself works.
        #expect(log.text.contains("Failed to answer"))
        #expect(log.text.contains("/api/days"))
        #expect(log.text.contains("Claude answered 400"))
    }
}
