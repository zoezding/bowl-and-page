import Configuration
import EntryReader
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// Signing in with a Google of our own, and never with the real one.
@Suite
struct SignInTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")

    // MARK: Getting in

    @Test
    func theTrialIsStillThereAfterSigningIn() async throws {
        try await withGoogle { client, config, google in
            let invite = ["Ming", "--line", "I saved you a seat."]
            var browser = Browser(invite: try await newCode(invite, config: config))
            let soup = UUID()
            browser.session = try await browser.write("Noodle soup", id: soup, start: Start(), in: client).session
            _ = try await browser.write("Toast", in: client)
            _ = try await browser.write("Tea", in: client)
            try await bring("the-route", to: soup, config: config)
            let answer = #"{"badge": "the-route", "choice": "small intestine", "entry": "\#(soup)"}"#
            #expect(try await browser.ask(.post, "/api/answers", body: answer, in: client).status == .ok)
            let before = try #require(try await browser.days(in: client))
            #expect(before.first?.entries.count == 3)
            #expect(before.first?.entries.first?.badge?.coloured != nil)
            #expect(try await browser.write("Rice", in: client).status == .conflict)
            let onTrial = browser

            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/today?google=welcome&entries=3")
            #expect(browser.signIn == nil)
            let seat = Session.Seat(name: "Ming", line: "I saved you a seat.")
            #expect(try await browser.session(in: client) == Session(who: "member", seat: seat, canSignIn: true))
            #expect(try await browser.days(in: client) == before)

            // Nothing runs out any more.
            let fourth = try await browser.write("Rice", in: client)
            #expect(fourth.status == .ok)
            #expect(fourth.written?.left == nil && fourth.written?.keptUntil == nil)
            #expect(try await browser.days(in: client)?.first?.entries.count == 4)
            #expect(try await browser.ask(.delete, "/api/entries/\(soup)", in: client).status == .noContent)
            #expect(try await browser.days(in: client)?.first?.entries.map(\.words) == ["Toast", "Tea", "Rice"])

            // The key from before opens nothing.
            #expect(browser.session != onTrial.session)
            #expect(try await onTrial.days(in: client) == nil)
        }
    }

    @Test
    func anAccountOpensTheDiaryInAnyBrowser() async throws {
        try await withGoogle { client, config, google in
            var phone = Browser(invite: try await newCode(["Ming"], config: config))
            phone.session = try await phone.write("Noodle soup", start: Start(), in: client).session
            _ = try await phone.signIn(as: ming, at: google, in: client)

            // It has no invite, and the address has changed at Google.
            var computer = Browser()
            let moved = GoogleAccount(id: ming.id, email: "ming@new.example.com")
            let page = try await computer.signIn(as: moved, at: google, in: client)
            #expect(page == "/today")
            #expect(try await computer.days(in: client) == phone.days(in: client))
            #expect(try await computer.days(in: client)?.first?.entries.map(\.words) == ["Noodle soup"])
            #expect(try await count("users WHERE email = 'ming@new.example.com'", config: config) == 1)
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func signingInComesBeforeWriting() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/today")
            let seat = Session.Seat(name: "Ming")
            let session = Session(who: "member", seat: seat, needsTicks: true, canSignIn: true)
            #expect(try await browser.session(in: client) == session)

            // The two ticks are asked once, and nothing is saved before.
            #expect(try await browser.write("Toast", in: client).status == .forbidden)
            #expect(try await browser.write("Toast", start: Start(ai: false), in: client).status == .forbidden)
            #expect(try await count("entries", config: config) == 0)
            #expect(try await browser.write("Toast", start: Start(), in: client).status == .ok)
            for word in ["Tea", "Rice", "Soup"] {
                #expect(try await browser.write(word, in: client).status == .ok)
            }
            #expect(try await browser.session(in: client) == Session(who: "member", seat: seat, canSignIn: true))
            #expect(try await count("users WHERE time_zone = 'America/Toronto'", config: config) == 1)
        }
    }

    @Test
    func whoIsSignedInAndPressesTwiceWritesOnce() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await browser.signIn(as: ming, at: google, in: client)
            let member = browser
            let id = UUID()
            let replies = try await together(5) { _ in
                try await member.write("Toast", id: id, start: Start(), in: client)
            }
            // The last one gets the result. The others hear that it's still being sorted, or done.
            #expect(replies.allSatisfy { [.ok, .accepted].contains($0.status) && $0.cookie == nil })
            #expect(try await count("entries", config: config) == 1)
            // Other words with the same id would be lost without a sign, so they are refused.
            #expect(try await member.write("Tea", id: id, in: client).status == .badRequest)
            #expect(try await member.days(in: client)?.first?.entries.map(\.words) == ["Toast"])
        }
    }

    // MARK: Joining the diary they have

    @Test
    func aTrialJoinsTheDiaryTheyHave() async throws {
        try await withGoogle { client, config, google in
            var (computer, phone) = try await twoTrials(in: client, config: config)
            _ = try await computer.signIn(as: ming, at: google, in: client)
            #expect(try await computer.days(in: client)?.first?.entries.map(\.words) == ["Noodle soup"])

            let page = try await phone.signIn(as: ming, at: google, in: client)
            #expect(page == "/today?google=welcome&entries=2")
            let days = try await phone.days(in: client)
            #expect(days?.first?.entries.map(\.words) == ["Noodle soup", "Toast", "Tea"])
            #expect(try await computer.days(in: client) == days)
            #expect(try await phone.write("Rice", in: client).status == .ok)
            #expect(try await count("users", config: config) == 1)
            #expect(try await count("sessions", config: config) == 2)
        }
    }

    @Test
    func pressingTwiceMovesEachEntryOnce() async throws {
        try await withGoogle { client, config, google in
            var (computer, phone) = try await twoTrials(in: client, config: config)
            _ = try await computer.signIn(as: ming, at: google, in: client)
            let onTrial = phone
            let sessions = try await together(6) { [ming] _ in
                var tab = onTrial
                let page = try await tab.signIn(as: ming, at: google, in: client)
                #expect(["/today", "/today?google=welcome&entries=2"].contains(page))
                return tab.session
            }
            for session in sessions {
                let days = try await Browser(session: session).days(in: client)
                #expect(days?.first?.entries.map(\.words) == ["Noodle soup", "Toast", "Tea"])
            }
            #expect(try await count("entries", config: config) == 3)
            #expect(try await count("users", config: config) == 1)
        }
    }

    /// Someone who signed in on one phone before writing anything, and ticked the boxes on another.
    @Test
    func theTicksOfTheTrialCount() async throws {
        try await withGoogle { client, config, google in
            let code = try await newCode(["Ming"], config: config)
            var phone = Browser(invite: code)
            phone.session = try await phone.write("Toast", start: Start(), in: client).session
            var computer = Browser(invite: code)
            _ = try await computer.signIn(as: ming, at: google, in: client)
            #expect(try await computer.session(in: client).needsTicks == true)

            _ = try await phone.signIn(as: ming, at: google, in: client)
            #expect(try await computer.session(in: client).needsTicks == nil)
            #expect(try await count("users WHERE time_zone = 'America/Toronto'", config: config) == 1)
        }
    }

    /// Iron and water are coloured in on both sides, and each side was first once.
    @Test
    func aBadgeKeepsTheEarlierDayAndTheRestComesAlong() async throws {
        try await withDiary { diary, code in
            let noon = try Date("2026-12-24T12:00:00Z", strategy: .iso8601)
            func day(_ number: Double) -> Date { noon.addingTimeInterval(number * 24 * 60 * 60) }
            func colour(_ badge: String, on now: Date, by writing: Writing, in browser: SessionToken) async throws {
                let bring: PostgresQuery = "UPDATE entries SET badge = \(badge) WHERE id = \(writing.id)"
                try await diary.postgres.query(bring, logger: logger)
                let answer = Answer(
                    entry: writing.id, badge: badge, question: "\(badge)-book", choice: "yes", isRight: true
                )
                #expect(try await diary.save(answer, in: browser, at: now))
            }

            let toast = Writing(words: "Toast", invite: code, tickedIn: .gmt)
            let phone = try newBrowser(await diary.save(toast, at: day(0)))
            let soup = Writing(words: "Soup", invite: code, tickedIn: .gmt)
            var computer = try newBrowser(await diary.save(soup, at: day(0)))
            guard case .signedIn(let signedIn, 1) = try await diary.signIn(ming, in: computer, with: code, at: day(0))
            else { throw NotSignedIn() }
            computer = signedIn

            try await colour("iron", on: day(1), by: toast, in: phone)
            try await colour("iron", on: day(2), by: soup, in: computer)
            try await colour("water", on: day(2), by: soup, in: computer)
            try await colour("water", on: day(3), by: toast, in: phone)
            try await colour("fats", on: day(3), by: toast, in: phone)
            // In a hard time on the phone, and something about their health.
            try await diary.postgres.query(
                "UPDATE users SET badges_stopped_at = \(day(3)) WHERE google_id IS NULL", logger: logger
            )
            try await diary.postgres.query(
                "INSERT INTO health_notes (entry_id, kind) VALUES (\(toast.id), 'pregnancy')", logger: logger
            )

            guard case .signedIn(_, 1) = try await diary.signIn(ming, in: phone, with: code, at: day(4))
            else { throw NotSignedIn() }
            let badges = try await diary.postgres.query(
                "SELECT badge, day::text, entry_id FROM user_badges ORDER BY badge", logger: logger
            ).collect().map { try $0.decode((String, String, UUID).self) }
            #expect(badges.map(\.0) == ["fats", "iron", "water"])
            #expect(badges.map(\.1) == ["2026-12-27", "2026-12-25", "2026-12-26"])
            #expect(badges.map(\.2) == [toast.id, toast.id, soup.id])
            let answers = try await diary.postgres.query("SELECT 1 FROM answers", logger: logger).collect()
            #expect(answers.count == 5)
            let days = try await diary.days(in: computer, at: day(4))
            #expect(days?.areBadgesStopped == true)
            #expect(days?.healthNotes == [.pregnancy])
            #expect(try await diary.owner(in: phone, at: day(4)) == nil)
        }
    }

    /// What it finds must not get lost, because the entry can be a serious one.
    @Test
    func whileClaudeIsReadingAnEntryItMovesToo() async throws {
        try await withDiary { [ming] diary, code in
            let toast = Writing(words: "Toast", invite: code, tickedIn: .gmt)
            let computer = try newBrowser(await diary.save(toast, at: .now))
            guard case .signedIn(let member, _) = try await diary.signIn(ming, in: computer, with: nil, at: .now)
            else { throw NotSignedIn() }
            // Another invite, because the first one is taken by now.
            let another = InviteCode()
            try await diary.postgres.save(Invite(name: "Ming"), under: another, logger: logger)
            let entry = Writing(words: "Barely ate today", invite: another, tickedIn: .gmt)
            let phone = try newBrowser(await diary.save(entry, at: .now))

            let reader = StandIn { _ in
                _ = try await diary.signIn(ming, in: phone, with: another, at: .now)
                var reading = EntryReading.nothing
                reading.safety = .restricting
                return reading
            }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            // The first answer was for the trial. The second one doesn't have to wait for its turn.
            #expect(await sorter.processEntry(entry.id) == .waits)
            #expect(await sorter.processEntry(entry.id) == .saved)
            let days = try await diary.days(in: member, at: .now)
            #expect(days?.areBadgesStopped == true)
            #expect(days?.days.first?.entries.map(\.safety) == [.allClear, .restricting])
        }
    }

    // MARK: Not getting in

    @Test
    func anAccountWithoutAnInviteLeavesNothing() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser()
            var page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/?google=no-invite")
            #expect(browser.session == nil)
            browser.invite = InviteCode().text
            page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/?google=no-invite")
            #expect(try await count("users", config: config) == 0)
            #expect(try await count("sessions", config: config) == 0)
        }
    }

    @Test
    func aSecondAccountCanNotTakeTheSeat() async throws {
        try await withGoogle { client, config, google in
            let invite = try await newCode(["Ming"], config: config)
            var secondPhone = Browser(invite: invite)
            secondPhone.session = try await secondPhone.write("Toast", start: Start(), in: client).session
            let before = try await secondPhone.session(in: client)
            var phone = Browser(invite: invite)
            var page = try await phone.signIn(as: ming, at: google, in: client)
            #expect(page == "/today")

            // Their trial stays until its date.
            page = try await secondPhone.signIn(as: lin, at: google, in: client)
            #expect(page == "/today?google=taken")
            let after = try await secondPhone.session(in: client)
            #expect(after.who == "trial" && after.left == 0 && after.keptUntil == before.keptUntil)
            #expect(try await secondPhone.days(in: client)?.first?.entries.map(\.words) == ["Toast"])

            var friend = Browser(invite: invite)
            page = try await friend.signIn(as: lin, at: google, in: client)
            #expect(page == "/")
            #expect(try await friend.session(in: client) == Session(who: "taken", canSignIn: true))
            #expect(friend.session == nil)
            #expect(try await count("users WHERE google_id IS NOT NULL", config: config) == 1)
        }
    }

    @Test
    func aSeatThatWasDeletedIsTakenToo() async throws {
        try await withGoogle { client, config, google in
            var (computer, phone) = try await twoTrials(in: client, config: config)
            _ = try await computer.signIn(as: ming, at: google, in: client)
            #expect(try await computer.ask(.delete, "/api/account", in: client).status == .noContent)

            let page = try await phone.signIn(as: lin, at: google, in: client)
            #expect(page == "/today?google=taken")
            #expect(try await phone.session(in: client).who == "trial")
            #expect(try await phone.days(in: client)?.first?.entries.map(\.words) == ["Toast", "Tea"])
            #expect(try await count("users WHERE google_id IS NOT NULL", config: config) == 0)
        }
    }

    @Test
    func twoAtTheSameMomentTakeOneSeat() async throws {
        try await withGoogle { client, config, google in
            let invite = try await newCode(["Ming"], config: config)
            let pages = try await withThrowingTaskGroup(of: String.self) { group in
                for number in 0..<6 {
                    group.addTask {
                        var browser = Browser(invite: invite)
                        let account = GoogleAccount(id: "\(number)", email: nil)
                        return try await browser.signIn(as: account, at: google, in: client)
                    }
                }
                return try await group.reduce(into: []) { $0.append($1) }
            }
            #expect(pages.sorted() == ["/", "/", "/", "/", "/", "/today"])
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func pressingTwiceMakesOneDiary() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            let onTrial = browser
            let sessions = try await together(6) { [ming] _ in
                var tab = onTrial
                let page = try await tab.signIn(as: ming, at: google, in: client)
                #expect(page.hasPrefix("/today"))
                return tab.session
            }
            for session in sessions {
                let days = try await Browser(session: session).days(in: client)
                #expect(days?.first?.entries.map(\.words) == ["Toast"])
            }
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func cancellingChangesNothing() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let guest = try await browser.comeBack(
                google.cancel(at: browser.goToGoogle(in: client)), in: client
            )
            #expect(guest == "/sign-in?google=cancelled")

            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            let before = browser
            let onTrial = try await browser.comeBack(
                google.cancel(at: browser.goToGoogle(in: client)), in: client
            )
            #expect(onTrial == "/today?google=cancelled")
            #expect(browser.session == before.session && browser.signIn == nil)
            #expect(try await browser.session(in: client).who == "trial")
        }
    }

    @Test
    func googleDoesNotAnswer() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            for trouble in [StandInGoogle.Trouble.down, .noSense, .refusesUs] {
                google.have(trouble)
                let page = try await browser.signIn(as: ming, at: google, in: client)
                #expect(page == "/sign-in?google=down", "\(trouble)")
                #expect(try await browser.session(in: client).who == "trial")
            }
            // A moment later it does.
            google.have(nil)
            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/today?google=welcome&entries=1")
        }
    }

    @Test
    func nobodyWaitsLongForGoogle() async throws {
        try await withGoogle(patience: .milliseconds(100)) { client, config, google in
            google.have(.slow)
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/sign-in?google=down")
            #expect(browser.session == nil)
        }
        #expect(Google(clientID: "", clientSecret: "", wayBack: "").patience == .seconds(10))
    }

    // MARK: Answers that aren't for us

    @Test
    func onlyBelievesWhatGoogleSignedForThisSignIn() async throws {
        try await withGoogle { client, config, google in
            let invite = try await newCode(["Ming"], config: config)
            for trick in StandInGoogle.Trick.allCases {
                google.play(trick)
                var browser = Browser(invite: invite)
                let page = try await browser.signIn(as: ming, at: google, in: client)
                #expect(page == "/sign-in?google=down", "\(trick)")
                #expect(browser.session == nil, "\(trick)")
            }
            #expect(try await count("users", config: config) == 0)
        }
    }

    /// Otherwise someone could be handed the end of another person's sign-in, and write in their diary.
    @Test
    func theAnswerBelongsToThisBrowser() async throws {
        try await withGoogle { client, config, google in
            let invite = try await newCode(["Ming"], config: config)
            var stranger = Browser()
            let way = try await google.choose(lin, at: stranger.goToGoogle(in: client))

            // Without a sign-in of their own, during another one, and with a cookie we never made.
            var without = Browser(invite: invite)
            var page = try await without.comeBack(way, in: client)
            #expect(page == "/sign-in?google=cancelled")
            var other = Browser(invite: invite)
            _ = try await other.goToGoogle(in: client)
            page = try await other.comeBack(way, in: client)
            #expect(page == "/sign-in?google=cancelled")
            var odd = Browser(invite: invite, signIn: "state.nonce.verifier")
            page = try await odd.comeBack(way, in: client)
            #expect(page == "/sign-in?google=cancelled")
            // We notice it ourselves, before Google does.
            #expect(google.timesAsked == 0)
            #expect(try await count("users", config: config) == 0)
        }
    }

    @Test
    func aCodeWorksOnce() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            let way = try await google.choose(ming, at: browser.goToGoogle(in: client))
            let atGoogle = browser
            var page = try await browser.comeBack(way, in: client)
            #expect(page == "/today")
            // They go back in the browser. The cookie is gone, and the code would be used up as well.
            page = try await browser.comeBack(way, in: client)
            #expect(page == "/today?google=cancelled")
            var again = atGoogle
            page = try await again.comeBack(way, in: client)
            #expect(page == "/sign-in?google=cancelled")
            #expect(again.session == nil)
        }
    }

    // MARK: What we ask for, and what we keep

    @Test
    func weAskGoogleForNoMoreThanWeNeed() async throws {
        try await withGoogle { client, _, _ in
            let cookies = try await client.execute(uri: "/auth/google", method: .get) { response in
                #expect(response.status == .found)
                let address = try #require(response.headers[.location])
                #expect(address.hasPrefix("https://accounts.google.com/o/oauth2/v2/auth?"))
                #expect(!address.contains(StandInGoogle.clientSecret.replacing(" ", with: "%20")))
                let asked = try StandInGoogle.fields(of: address)
                #expect(asked["scope"] == "openid email")
                #expect(asked["redirect_uri"] == "https://bowlandpage.test/auth/google/callback")
                #expect(
                    Set(asked.keys) == [
                        "client_id", "redirect_uri", "response_type", "scope", "state", "nonce",
                        "code_challenge", "code_challenge_method",
                    ]
                )
                return response.headers[values: .setCookie]
            }
            let cookie = try #require(cookies.first)
            #expect(cookies.count == 1)
            #expect(cookie.contains("; Path=/auth/google") && cookie.contains("; Max-Age=600"))
        }
    }

    /// Once someone is signed in, the seven days are over for good.
    @Test
    func aDiaryNoLongerRunsOut() async throws {
        try await withDiary { diary, invite in
            let day = 24.0 * 60 * 60
            let start = Date(timeIntervalSince1970: 1_800_000_000)
            let first = Writing(words: "Toast", invite: invite, tickedIn: .gmt)
            let trial = try newBrowser(try await diary.save(first, at: start))
            let signedIn = try await diary.signIn(
                ming, in: trial, with: nil, at: start.addingTimeInterval(6 * day)
            )
            guard case .signedIn(let browser, entries: 1) = signedIn else {
                Issue.record("\(signedIn)")
                return
            }
            let later = start.addingTimeInterval(30 * day)
            await deleteWhatRanOut(in: diary.postgres, at: later, logger: diary.logger)
            let member = DiaryOwner.member(
                hasTicked: true, invite: Invite(name: "Ming", isTaken: true), suggestsTelegram: true)
            #expect(try await diary.owner(in: browser, at: later) == member)
            #expect(try await diary.days(in: browser, at: later)?.days.last?.entries.map(\.words) == ["Toast"])
        }
    }

    @Test
    func theLogSaysNothingAboutThem() async throws {
        let log = Log()
        let google = StandInGoogle()
        try await Application(router: google.router()).test(.live) { live in
            var handlers = try Handlers.forTests()
            handlers.google = google.asWeKnowIt(port: try #require(live.port))
            let app = Application(
                router: try buildRouter(handlers: handlers, siteAddress: "https://bowlandpage.test"),
                logger: log.logger
            )
            try await app.test(.live) { client in
                var browser = Browser()
                var secrets: [String] = []
                for trick in [nil, StandInGoogle.Trick.expired] {
                    if let trick { google.play(trick) }
                    let way = try await google.choose(ming, at: browser.goToGoogle(in: client))
                    secrets += try StandInGoogle.fields(of: way).filter { ["code", "state"].contains($0.key) }.values
                    secrets += try #require(browser.signIn).split(separator: ".").map(String.init)
                    _ = try await browser.comeBack(way, in: client)
                }
                #expect(secrets.count == 10 && google.tokens.count == 2)
                secrets += google.tokens + [StandInGoogle.clientSecret, ming.id, "ming@"]
                for secret in secrets {
                    #expect(!log.text.contains(secret), "\(secret)")
                }
                // The log itself works.
                #expect(log.text.contains("/auth/google/callback"))
                #expect(log.text.contains("untrusted"))
            }
        }
    }

    // MARK: Signing out

    @Test
    func signingOutOnlyClosesThisBrowser() async throws {
        try await withGoogle { client, config, google in
            var phone = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await phone.signIn(as: ming, at: google, in: client)
            var computer = Browser()
            _ = try await computer.signIn(as: ming, at: google, in: client)
            let before = computer

            let reply = try await computer.ask(.post, "/auth/logout", in: client)
            #expect(reply.status == .noContent)
            computer.keep(try #require(reply.cookie))
            #expect(computer.session == nil)
            // Whoever copied the key can't use it either.
            #expect(try await before.session(in: client).who == "stranger")
            #expect(try await phone.session(in: client).who == "member")
            #expect(try await count("sessions", config: config) == 1)
        }
    }

    /// Without an account, the key is the only way to what they wrote.
    @Test
    func aTrialCanNotBeSignedOut() async throws {
        try await withGoogle { client, config, _ in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            let reply = try await browser.ask(.post, "/auth/logout", in: client)
            #expect(reply.status == .noContent && reply.cookie == nil)
            #expect(try await browser.session(in: client).who == "trial")
        }
    }

    @Test
    func anotherSiteCanNotSignSomeoneOut() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await browser.signIn(as: ming, at: google, in: client)
            let headers: HTTPFields = [
                .init("Sec-Fetch-Site")!: "cross-site", .cookie: "session=\(try #require(browser.session))",
            ]
            try await client.execute(uri: "/auth/logout", method: .post, headers: headers) { response in
                #expect(response.status == .forbidden)
            }
            #expect(try await browser.session(in: client).who == "member")
        }
    }

    // MARK: Until Zoe turns it on

    @Test
    func withoutAProjectAtGoogleNobodySignsIn() async throws {
        try await withSite { client, config in
            let browser = Browser(invite: try await newCode(["Ming"], config: config))
            #expect(try await browser.session(in: client).canSignIn == nil)
            for address in ["/auth/google", "/auth/google/callback?state=a&code=b"] {
                try await client.execute(uri: address, method: .get) { response in
                    #expect(response.status == .notFound)
                    #expect(response.headers[.setCookie] == nil)
                }
            }
        }
        let secret = ["google.client.secret": ConfigValue(.string("s"), isSecret: true)] as [AbsoluteConfigKey: ConfigValue]
        #expect(google(from: testConfig(overrides: secret)) == nil)
        var both = secret
        both["google.client.id"] = ConfigValue(.string(" id\n"), isSecret: false)
        let ours = try #require(google(from: testConfig(overrides: both)))
        #expect(ours.clientID == "id" && ours.wayBack.hasSuffix("/auth/google/callback"))
    }

    // MARK: Helpers

    /// The same link on two devices. One has "Noodle soup", and the other "Toast" and "Tea".
    private func twoTrials(
        in client: any TestClientProtocol, config: ConfigReader
    ) async throws -> (computer: Browser, phone: Browser) {
        let code = try await newCode(["Ming"], config: config)
        var computer = Browser(invite: code)
        computer.session = try await computer.write("Noodle soup", start: Start(), in: client).session
        var phone = Browser(invite: code)
        phone.session = try await phone.write("Toast", start: Start(), in: client).session
        _ = try await phone.write("Tea", in: client)
        return (computer, phone)
    }
}

private struct NotSignedIn: Error {}

private let logger = Logger(label: "tests")
