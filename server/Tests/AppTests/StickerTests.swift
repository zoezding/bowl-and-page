import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// The badges someone colours in in the book, without an account and with one. Most of these need a real
/// PostgreSQL.
@Suite
struct StickerTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let vancouver = TimeZone(identifier: "America/Vancouver")!
    /// In Vancouver it is still the evening of the 24th.
    private let evening = try! Date("2026-12-25T04:00:00Z", strategy: .iso8601)

    // MARK: Without an account

    @Test
    func nothingIsKeptBeforeTheFirstRightAnswer() async throws {
        try await withSite { client, config in
            var reader = Browser()
            let wrong = try await reader.answerInTheBook("grain-foods", "beans", in: client)
            #expect(!wrong.right && wrong.kept == nil)
            #expect(try await reader.stickers(in: client) == Stickers())
            #expect(reader.session == nil)
            #expect(try await count("users", config: config) == 0)

            let right = try await reader.answerInTheBook("grain-foods", "tortilla", in: client)
            let kept = try #require(right.kept)
            let coloured = [Stickers.Coloured(id: "grain-foods", date: kept.date)]
            #expect(try await reader.stickers(in: client) == Stickers(coloured: coloured, keptUntil: kept.until))
            #expect(kept.until != nil)
            // Neither a tick nor an invite, and everything goes after seven days.
            let anonymous = "users WHERE num_nonnulls(adult_at, ai_consent_at, invite_id, google_id) = 0"
            #expect(try await count(anonymous + " AND expires_at - created_at = '7 days'", config: config) == 1)

            // A second one needs no new record, and nobody else sees them.
            let key = reader.session
            #expect(try await reader.answerInTheBook("water", "cucumber", in: client).kept == kept)
            #expect(reader.session == key)
            #expect(try await reader.stickers(in: client).coloured.map(\.id) == ["grain-foods", "water"])
            #expect(try await count("users", config: config) == 1)
            #expect(try await Browser().stickers(in: client) == Stickers())

            // It isn't a diary.
            #expect(try await reader.session(in: client) == Session(who: "stranger"))
            #expect(try await reader.days(in: client) == nil)
            #expect(try await reader.write("Toast", start: Start(), in: client).status == .forbidden)
        }
    }

    @Test
    func theStampHasTheFirstDayAndAllGoAfterSeven() async throws {
        try await withDiary { diary, _ in
            let (browser, kept) = try await diary.addReader(colouring: "water", from: vancouver, at: evening)
            #expect(kept == Kept(date: "2026-12-24", until: "2026-12-31"))
            func colour(_ badge: String, after hours: Double) async throws -> Kept? {
                try await diary.colour(
                    badge, in: browser, from: vancouver, at: evening.addingTimeInterval(hours * 60 * 60))
            }
            #expect(try await colour("fats", after: 1) == kept)
            #expect(try await colour("bones", after: 24)?.date == "2026-12-25")
            // Right again changes neither its day nor its place.
            #expect(try await colour("water", after: 25) == kept)
            let badges = try await diary.badges(in: browser, at: evening)
            #expect(badges?.coloured.map(\.id) == ["water", "fats", "bones"])
            #expect(badges?.coloured.map(\.date) == ["2026-12-24", "2026-12-24", "2026-12-25"])
            #expect(badges?.keptUntil == "2026-12-31")

            #expect(try await colour("iron", after: 7 * 24) == nil)
            let nextWeek = evening.addingTimeInterval(7 * 24 * 60 * 60)
            #expect(try await diary.badges(in: browser, at: nextWeek) == nil)
            await deleteWhatRanOut(in: diary.postgres, at: nextWeek, logger: diary.logger)
            let left = try await diary.postgres.query("SELECT FROM user_badges", logger: diary.logger).collect()
            #expect(left.isEmpty)
        }
    }

    @Test
    func twentyNewOnesADayFromOneAddress() async throws {
        try await withSite { client, config in
            var first = Browser(address: "203.0.113.7")
            _ = try await first.answerInTheBook("water", "cucumber", in: client)
            for _ in 2...20 {
                var reader = Browser(address: "203.0.113.7")
                #expect(try await reader.answerInTheBook("water", "cucumber", in: client).kept != nil)
            }
            // The answer is right all the same, but there is nothing about them.
            var tooMany = Browser(address: "203.0.113.7")
            let answer = try await tooMany.answerInTheBook("water", "cucumber", in: client)
            #expect(answer.right && answer.kept == nil && tooMany.session == nil)
            #expect(try await count("users", config: config) == 20)

            // Whoever has a record goes on, and so does everyone at another address.
            #expect(try await first.answerInTheBook("grain-foods", "tortilla", in: client).kept != nil)
            var another = Browser(address: "203.0.113.8")
            #expect(try await another.answerInTheBook("water", "cucumber", in: client).kept != nil)
        }
    }

    @Test
    func theNextDayStartsOver() {
        let readers = NewReaders(perAddress: 2)
        func letIn(_ address: String?, after hours: Double = 0) -> Bool {
            readers.letIn(from: address, at: evening.addingTimeInterval(hours * 60 * 60))
        }
        #expect([letIn("203.0.113.7"), letIn("203.0.113.7"), letIn("203.0.113.7")] == [true, true, false])
        #expect(letIn("203.0.113.8"))
        // One computer can have all of these.
        #expect([letIn("2001:db8::1"), letIn("2001:db8:0:0:ffff::2"), letIn("2001:db8::3")] == [true, true, false])
        #expect(letIn("2001:db8:0:1::1"))
        // Without an address, everyone counts together.
        #expect([letIn(nil), letIn(nil), letIn(nil)] == [true, true, false])
        // Midnight in UTC is 20 hours later.
        #expect(!letIn("203.0.113.7", after: 19.9))
        #expect(letIn("203.0.113.7", after: 20))
    }

    // MARK: With a diary

    @Test
    func todayAndTheBookColourTheSameBadge() async throws {
        try await withSite { client, config in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let (soup, toast) = (UUID(), UUID())
            browser.session = try await browser.write("Noodle soup", id: soup, start: Start(), in: client).session
            _ = try await browser.write("Toast", id: toast, in: client)
            try await bring("the-route", to: soup, config: config)
            try await bring("water", to: toast, config: config)
            let onTrial = try await browser.session(in: client)
            let today = try #require(try await browser.days(in: client)?.first?.date)

            // In Today, twice.
            let answer = #"{"badge": "the-route", "choice": "small intestine", "entry": "\#(soup)"}"#
            for _ in 1...2 {
                #expect(try await browser.ask(.post, "/api/answers", body: answer, in: client).status == .ok)
            }
            let soupOfToday = Stickers.Coloured.Quote(date: today, words: "Noodle soup")
            #expect(
                try await browser.fromTheBook(in: client).coloured
                    == [.init(id: "the-route", date: today, broughtBy: soupOfToday)])

            // In the book, twice.
            let key = browser.session
            for _ in 1...2 {
                let answer = try await browser.answerInTheBook("water", "cucumber", in: client)
                #expect(answer.kept == .init(date: today, until: onTrial.keptUntil))
            }
            #expect(browser.session == key)
            let entries = try await browser.days(in: client)?.first?.entries
            #expect(entries?.map(\.badge?.coloured?.date) == [today, today])
            #expect(entries?.last?.badge?.coloured?.lesson.isEmpty == false)

            let stickers = try await browser.fromTheBook(in: client)
            #expect(stickers.coloured.map(\.id) == ["the-route", "water"])
            #expect(stickers.coloured.map(\.date) == [today, today] && stickers.keptUntil == onTrial.keptUntil)
            // Each knows the meal that brought it.
            #expect(try await count("user_badges WHERE entry_id IS NOT NULL AND kind <> 'hidden'", config: config) == 2)
        }
    }

    /// What Claude would find in the entries of the next tests. A semicolon starts another meal.
    private static let meals = StandIn { words in
        var reading = EntryReading.nothing
        reading.inEnglish = !words.contains("牛")
        if words.contains("dizzy") {
            reading.safety = .dizzyOrShaky
            return reading
        }
        if words.contains("Heard") {
            let isDetox = words.contains("detox")
            reading.claims = [.init(words: words, food: "bread", saysAvoid: !isDetox, aboutDieting: isDetox)]
        }
        reading.meals = words.split(separator: ";").map { meal in
            let isYesterday = meal.contains("Yesterday")
            return .init(
                dish: meal.contains("noodle soup") ? "Beef noodle soup" : "", dishIsPlural: false,
                time: .init(day: isYesterday ? .yesterday : .notSaid, clock: "", half: .notSaid, part: .notSaid),
                foods: meal.contains("Walnuts") ? [.init(words: "Walnuts", food: "nuts")] : []
            )
        }
        return reading
    }

    @Test
    func whatWaitsKnowsItsMeal() async throws {
        try await withSite(reader: Self.meals) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = (1...6).map { _ in UUID() }
            ming.session = try await ming.write("🍜Beef noodle soup", id: ids[0], start: Start(), in: client).session
            // Whoever is signed in can write more than three.
            try await run("UPDATE users SET google_id = '1001', expires_at = NULL", config: config)
            let day = try #require(try await ming.days(in: client)?.first?.date)
            // How they slept, what they heard and a long run have nothing to do with the soup.
            let others = ["; Walnuts", ", slept badly", ". Is it good for colds?", ". It’s 50% better", ", ran 5 km"]
                .map { "Beef noodle soup" + $0 }
            for (id, words) in zip(ids.dropFirst(), others) { _ = try await ming.write(words, id: id, in: client) }
            let brought = [
                ("iron", nil), ("fats", "nuts"), ("hunger-has-many-causes", nil), ("link-or-cause", nil),
                ("big-or-small-risk", nil), ("needs-change", nil),
            ]
            for (id, (badge, food)) in zip(ids, brought) {
                try await bring(badge, by: food, to: id, config: config)
            }
            #expect(
                try await ming.stickers(in: client).waiting == [
                    .init(id: "needs-change"),
                    .init(id: "big-or-small-risk", heard: true),
                    .init(id: "link-or-cause", heard: true),
                    .init(id: "hunger-has-many-causes"),
                    .init(id: "fats", meal: .init(date: day, name: "walnuts")),
                    .init(id: "iron", meal: .init(date: day, name: "beef noodle soup")),
                ])

            // In colour it no longer waits, and its slip has what they wrote, letter for letter.
            _ = try await ming.answerInTheBook("iron", "beef", in: client)
            let after = try await ming.fromTheBook(in: client)
            #expect(
                after.waiting.map(\.id) == [
                    "needs-change", "big-or-small-risk", "link-or-cause", "hunger-has-many-causes", "fats",
                ])
            // The walnuts brought a food badge too, and that one was in colour before.
            #expect(after.coloured.map(\.id) == ["nuts", "iron"])
            #expect(after.coloured.last?.broughtBy == .init(date: day, words: "🍜Beef noodle soup"))
            let edit = #"{"words": "Beef noodle soup with an egg"}"#
            _ = try await ming.ask(.patch, "/api/entries/\(ids[0])", body: edit, in: client)
            let edited = try await ming.fromTheBook(in: client).coloured.last?.broughtBy
            #expect(edited == .init(date: day, words: "Beef noodle soup with an egg"))

            // While badges are stopped, nothing they wrote stands in the book.
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            let stopped = try await ming.fromTheBook(in: client)
            #expect(stopped.waiting == [] && stopped.coloured.map(\.broughtBy) == [nil, nil])
        }
    }

    @Test
    func neverQuotesAHardDay() async throws {
        try await withSite(reader: Self.meals) { client, config in
            // Someone else's hard day changes nothing for Ming.
            let lin = Browser(invite: try await newCode(["Lin"], config: config))
            _ = try await lin.write("Felt dizzy", start: Start(), in: client)

            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID()]
            ming.session = try await ming.write("Walnuts", id: ids[0], start: Start(), in: client).session
            _ = try await ming.write("Yesterday beef noodle soup", id: ids[1], in: client)
            try await bring("fats", by: "nuts", to: ids[0], config: config)
            try await bring("iron", to: ids[1], config: config)
            _ = try await ming.answerInTheBook("iron", "beef", in: client)
            let days = try #require(try await ming.days(in: client)).map(\.date)
            let before = try await ming.fromTheBook(in: client)
            #expect(before.waiting == [.init(id: "fats", meal: .init(date: days[0], name: "walnuts"))])
            let walnuts = Stickers.Coloured.Quote(date: days[0], words: "Walnuts")
            let soup = Stickers.Coloured.Quote(date: days[1], words: "Yesterday beef noodle soup")
            #expect(before.coloured.map(\.broughtBy) == [walnuts, soup])
            #expect(try await ming.days(with: "nuts", in: client) == [walnuts])

            // Then something sounds serious, today. The soup was yesterday, but they wrote it today.
            _ = try await ming.write("Felt dizzy", in: client)
            let hard = try await ming.fromTheBook(in: client)
            #expect(hard.waiting == [.init(id: "fats")])
            #expect(hard.coloured.map(\.broughtBy) == [nil, nil])
            #expect(try await ming.days(with: "nuts", in: client) == [])
        }
    }

    /// Whoever mentioned a pregnancy only reads about the example in the section about iron. In the one
    /// about fats it doesn't matter.
    @Test
    func aHealthNoteKeepsMealsOutOfItsSections() async throws {
        try await withSite(reader: Self.meals) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID()]
            ming.session = try await ming.write("Beef noodle soup", id: ids[0], start: Start(), in: client).session
            _ = try await ming.write("Yesterday beef noodle soup", id: ids[1], in: client)
            for (id, badge) in zip(ids, ["iron", "fats"]) { try await bring(badge, to: id, config: config) }
            let before = try await ming.stickers(in: client).waiting
            #expect(before.map(\.id) == ["fats", "iron"])
            #expect(before.map(\.meal?.name) == ["beef noodle soup", "beef noodle soup"])

            try await run("INSERT INTO health_notes VALUES (\(ids[1]), 'pregnancy')", config: config)
            #expect(try await ming.stickers(in: client).waiting.map { $0.meal != nil } == [true, false])
            for (badge, choice) in [("iron", "beef"), ("fats", "K")] {
                _ = try await ming.answerInTheBook(badge, choice, in: client)
            }
            let coloured = try await ming.fromTheBook(in: client).coloured
            #expect(coloured.map(\.id) == ["iron", "fats"])
            #expect(coloured.map { $0.broughtBy != nil } == [false, true])
        }
    }

    /// New words are only quoted once they are read, because they may be serious. So is everything else
    /// from that day.
    @Test
    func neverQuotesWhatIsNotReadYet() async throws {
        try await withSite(reader: Self.meals) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID()]
            ming.session = try await ming.write("Beef noodle soup", id: ids[0], start: Start(), in: client).session
            _ = try await ming.write("Walnuts", id: ids[1], in: client)
            try await bring("iron", to: ids[0], config: config)
            try await bring("fats", by: "nuts", to: ids[1], config: config)
            for state in ["waiting", "given_up", "sorted"] {
                try await run("UPDATE entries SET state = \(state) WHERE id = \(ids[1])", config: config)
                let named = try await ming.stickers(in: client).waiting.map { $0.meal != nil }
                #expect(named == [state == "sorted", state == "sorted"], "\(state)")
                let words = try await ming.days(with: "nuts", in: client).map(\.words)
                #expect(words == (state == "sorted" ? ["Walnuts"] : []), "\(state)")
            }
        }
    }

    /// A sentence like that isn't left standing in the book.
    @Test
    func neverQuotesWhatIsAboutAvoidingOrDieting() async throws {
        try await withSite(reader: Self.meals) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let ids = [UUID(), UUID()]
            ming.session = try await ming.write(
                "Walnuts. Heard bread is bad", id: ids[0], start: Start(), in: client
            ).session
            _ = try await ming.write("Walnuts. Heard tea is a detox", id: ids[1], in: client)
            for (id, badge) in zip(ids, ["water", "link-or-cause"]) {
                try await bring(badge, to: id, config: config)
            }
            let waiting = try await ming.stickers(in: client).waiting
            #expect(waiting == [.init(id: "link-or-cause", heard: true), .init(id: "water")])
            try await run(
                "INSERT INTO user_badges SELECT user_id, badge, day, id FROM entries WHERE badge IS NOT NULL",
                config: config)
            #expect(try await ming.fromTheBook(in: client).coloured.map(\.broughtBy) == [nil, nil, nil])
            #expect(try await ming.days(with: "nuts", in: client) == [])
        }
    }

    @Test
    func onlyQuotesEnglish() async throws {
        try await withSite(reader: Self.meals) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            let entry = UUID()
            let words = "Beef noodle soup, 牛肉面. Walnuts"
            ming.session = try await ming.write(words, id: entry, start: Start(), in: client).session
            try await bring("iron", to: entry, config: config)
            #expect(try await ming.stickers(in: client).waiting == [.init(id: "iron")])
            _ = try await ming.answerInTheBook("iron", "beef", in: client)
            #expect(try await ming.fromTheBook(in: client).coloured.map(\.broughtBy) == [nil, nil])
            #expect(try await ming.days(with: "nuts", in: client) == [])
        }
    }

    @Test
    func theFirstEntryTakesThemAlong() async throws {
        try await withSite { client, config in
            var guest = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await guest.answerInTheBook("water", "cucumber", in: client)
            #expect(try await guest.session(in: client).who == "guest")
            #expect(try await guest.session(in: client).left == 3)
            #expect(try await guest.write("Toast", in: client).status == .forbidden)
            let before = guest

            guest.keep(try #require(try await guest.write("Toast", start: Start(), in: client).cookie))
            let onTrial = try await guest.session(in: client)
            #expect(onTrial.who == "trial" && onTrial.left == 2)
            let stickers = try await guest.fromTheBook(in: client)
            #expect(stickers.coloured.map(\.id) == ["water"] && stickers.keptUntil == onTrial.keptUntil)
            #expect(try await count("users", config: config) == 1)
            // The key from before opens nothing.
            #expect(try await before.stickers(in: client) == Stickers())
        }
    }

    /// Our answer to the first entry got lost, and then they colour something in before sending it again.
    @Test
    func aFirstEntryThatIsSentAgainTakesThemAlongToo() async throws {
        try await withSite { client, config in
            var guest = Browser(invite: try await newCode(["Ming"], config: config))
            let id = UUID()
            _ = try await guest.write("Toast", id: id, start: Start(), in: client)
            _ = try await guest.answerInTheBook("water", "cucumber", in: client)
            #expect(try await count("users", config: config) == 2)

            guest.keep(try #require(try await guest.write("Toast", id: id, start: Start(), in: client).cookie))
            #expect(try await guest.days(in: client)?.first?.entries.map(\.words) == ["Toast"])
            #expect(try await guest.fromTheBook(in: client).coloured.map(\.id) == ["water"])
            #expect(try await count("users", config: config) == 1)
            #expect(try await count("entries", config: config) == 1)
        }
    }

    @Test
    func theyAreStillThereAfterSigningIn() async throws {
        try await withGoogle { client, config, google in
            var reader = Browser(invite: try await newCode(["Ming"], config: config))
            let four = [
                ("grain-foods", "tortilla"), ("water", "cucumber"), ("fats", "K"), ("the-route", "small intestine"),
            ]
            for (section, choice) in four {
                #expect(try await reader.answerInTheBook(section, choice, in: client).right)
            }
            let before = try await reader.stickers(in: client)
            #expect(before.coloured.map(\.id) == four.map(\.0) && before.keptUntil != nil)

            let page = try await reader.signIn(as: ming, at: google, in: client)
            #expect(page == "/today")
            #expect(try await reader.stickers(in: client) == Stickers(coloured: before.coloured))
            #expect(try await reader.session(in: client).needsTicks == true)
            #expect(try await count("users WHERE expires_at IS NULL AND invite_id IS NOT NULL", config: config) == 1)

            // From another browser without an invite, they join the diary that is there.
            var phone = Browser()
            _ = try await phone.answerInTheBook("water", "cucumber", in: client)
            _ = try await phone.answerInTheBook("bones", "D", in: client)
            _ = try await phone.signIn(as: ming, at: google, in: client)
            let all = try await phone.stickers(in: client)
            #expect(all.coloured.map(\.id) == four.map(\.0) + ["bones"] && all.keptUntil == nil)
            #expect(try await reader.stickers(in: client) == all)
            #expect(try await count("users", config: config) == 1)
        }
    }

    /// Reading the book is for everyone, but an account needs an invite.
    @Test
    func aStickerIsNoInvite() async throws {
        try await withGoogle { client, config, google in
            var reader = Browser()
            _ = try await reader.answerInTheBook("water", "cucumber", in: client)
            #expect(try await reader.signIn(as: ming, at: google, in: client) == "/?google=no-invite")
            #expect(try await count("users WHERE google_id IS NOT NULL", config: config) == 0)
            #expect(try await reader.stickers(in: client).coloured.map(\.id) == ["water"])
        }
    }

    /// We know where someone is once they have ticked the boxes. Before that, only their browser does.
    @Test
    func theDayIsTheirs() async throws {
        try await withDiary { diary, code in
            guard case .signedIn(let member, _) = try await diary.signIn(ming, in: nil, with: code, at: evening)
            else { throw NotSignedIn() }
            let first = try await diary.colour("water", in: member, from: vancouver, at: evening)
            #expect(first == Kept(date: "2026-12-24"))

            let toast = Writing(words: "Toast", browser: member, tickedIn: .gmt)
            _ = try await diary.save(toast, at: evening)
            let second = try await diary.colour("fats", in: member, from: vancouver, at: evening)
            #expect(second == Kept(date: "2026-12-25"))
        }
    }

    @Test
    func inAHardTimeTheBookKnows() async throws {
        try await withSite { client, config in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            #expect(try await browser.stickers(in: client).stopped == nil)
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            #expect(try await browser.stickers(in: client).stopped == true)
        }
    }

    private struct NotSignedIn: Error {}
}
