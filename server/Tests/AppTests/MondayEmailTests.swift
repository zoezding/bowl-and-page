import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import Testing

@testable import App
@testable import EntryReader

/// The email that says on Monday that their week is ready, and the link that stops it. These need a real PostgreSQL.
@Suite
struct MondayEmailTests {
    /// Ming has an address, and wants the email unless the test says something else.
    private func withMing(
        wantsIt: Bool = true, _ trouble: StandInResend.Trouble? = nil,
        _ test: @Sendable (WeekTests.Ming, StandInResend, Resend) async throws -> Void
    ) async throws {
        let inbox = StandInResend(trouble)
        try await inbox.run { resend in
            try await WeekTests().withMing { ming in
                try await ming.diary.postgres.query(
                    "UPDATE users SET email = 'ming@example.com'", logger: ming.diary.logger)
                if wantsIt { try await ming.wants(true) }
                try await test(ming, inbox, resend)
            }
        }
    }

    /// All there is in it. What they ate or felt isn't.
    private func mail(to address: String = "ming@example.com", key: String) -> StandInResend.Mail {
        .init(
            from: "Bowl & Page <privacy@bowlandpage.com>", to: address, subject: "Your week is ready to read",
            text: """
                Your week from January 5 to 11 is ready to read:
                https://bowlandpage.test/week/2026-01-05

                You turned on this email in Settings. This link stops it:
                https://bowlandpage.test/emails/stop/\(key)

                """,
            headers: [
                "List-Unsubscribe": "<https://bowlandpage.test/emails/stop/\(key)>",
                "List-Unsubscribe-Post": "List-Unsubscribe=One-Click",
            ])
    }

    // MARK: When it comes

    @Test
    func itComesOnceOnMonday() async throws {
        try await withMing { ming, inbox, resend in
            let entries = try await ming.writeAboutSoup()
            for (date, clock) in [
                ("2026-01-11", "23:00"), ("2026-01-12", "06:59"), ("2026-01-12", "22:00"), ("2026-01-13", "07:00"),
            ] {
                try await ming.look(through: resend, date, clock)
            }
            #expect(inbox.tries == 0)
            try await ming.look(through: resend, "2026-01-12", "07:00")
            #expect(try await inbox.mails == [mail(key: ming.key())])

            // Not again, also when something changed since, and not in the week after.
            try await ming.look(through: resend, "2026-01-12", "07:10")
            _ = try await ming.diary.undo(entries[0], in: ming.browser, at: WeekTests.Ming.now("2026-01-12", "07:11"))
            try await ming.write("bean soup with beans yesterday", "2026-01-12", "07:12")
            for (date, clock) in [("2026-01-12", "07:20"), ("2026-01-12", "21:50"), ("2026-01-19", "07:00")] {
                try await ming.look(through: resend, date, clock)
            }
            #expect(inbox.tries == 1)
        }
    }

    @Test
    func onlyOneOfTwoServersSendsIt() async throws {
        try await withMing { ming, inbox, resend in
            try await ming.writeAboutSoup()
            _ = try await together(4) { _ in try await ming.look(through: resend, "2026-01-12", "07:00") }
            #expect(inbox.tries == 1)
        }
    }

    @Test
    func onlyWhoeverWantsItGetsIt() async throws {
        try await withMing(wantsIt: false) { ming, inbox, resend in
            try await ming.writeAboutSoup()
            try await ming.look(through: resend, "2026-01-12", "07:00")
            #expect(inbox.tries == 0)
            try await ming.wants(true)
            try await ming.look(through: resend, "2026-01-12", "07:10")
            #expect(inbox.mails.count == 1)

            try await ming.writeAboutRice("2026-01-12", "2026-01-13", "2026-01-14")
            try await ming.wants(false)
            try await ming.look(through: resend, "2026-01-19", "07:00")
            #expect(inbox.mails.count == 1)
            // The link in the first one still stops the next ones.
            try await ming.wants(true)
            try await ming.look(through: resend, "2026-01-19", "07:10")
            #expect(inbox.mails.count == 2)
            #expect(inbox.mails.first?.headers == inbox.mails.last?.headers)

            // Google didn't tell us their address.
            try await ming.writeAboutRice("2026-01-19", "2026-01-20", "2026-01-21")
            try await ming.diary.postgres.query("UPDATE users SET email = NULL", logger: ming.diary.logger)
            try await ming.look(through: resend, "2026-01-26", "07:00")
            #expect(inbox.tries == 2)
        }
    }

    /// Two days, or an entry that nobody has read yet: then the page has no summary either.
    @Test
    func noneComesWithoutASummary() async throws {
        try await withMing { ming, inbox, resend in
            try await ming.writeAboutRice("2026-01-05", "2026-01-07")
            try await ming.look(through: resend, "2026-01-12", "07:00")
            let third = try await ming.write("rice at noon", "2026-01-09", "13:00", isSorted: false)
            try await ming.look(through: resend, "2026-01-12", "07:10")
            #expect(inbox.tries == 0)
            try await ming.diary.postgres.query(
                "UPDATE entries SET state = 'sorted' WHERE id = \(third)", logger: ming.diary.logger)
            try await ming.write("rice yesterday", "2026-01-12", "07:15")
            try await ming.look(through: resend, "2026-01-12", "07:20")
            #expect(inbox.mails.count == 1)
        }
    }

    @Test
    func noneComesInAHardTime() async throws {
        try await withMing { ming, inbox, resend in
            try await ming.writeAboutSoup()
            let logger = ming.diary.logger
            let entry = try await ming.write("slept badly", "2026-01-12", "06:30")
            for safety in ["emergency", "not_wanting_to_live", "restricting"] {
                try await ming.diary.postgres.query(
                    "UPDATE entries SET safety = \(safety) WHERE id = \(entry)", logger: logger)
                try await ming.look(through: resend, "2026-01-12", "07:00")
            }
            try await ming.diary.postgres.query(
                "UPDATE entries SET safety = 'none' WHERE id = \(entry)", logger: logger)
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: logger)
            try await ming.look(through: resend, "2026-01-12", "07:10")
            #expect(inbox.tries == 0)

            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: logger)
            try await ming.look(through: resend, "2026-01-12", "07:20")
            #expect(inbox.mails.count == 1)
        }
    }

    @Test
    func everyoneGetsTheirOwn() async throws {
        try await withMing { ming, inbox, resend in
            try await ming.writeAboutSoup()
            let code = InviteCode(), logger = ming.diary.logger
            try await ming.diary.postgres.save(Invite(name: "Lin"), under: code, logger: logger)
            let hello = Writing(words: "Hello", invite: code, tickedIn: .gmt)
            let lin = WeekTests.Ming(
                diary: ming.diary,
                browser: try newBrowser(await ming.diary.save(hello, at: WeekTests.Ming.now("2026-01-05", "12:00"))))
            try await lin.writeAboutRice("2026-01-06", "2026-01-07", "2026-01-08")
            try await ming.diary.postgres.query("UPDATE entries SET state = 'sorted'", logger: logger)
            try await ming.diary.postgres.query(
                """
                UPDATE users SET google_id = '1002', email = 'lin@example.com', expires_at = NULL
                WHERE google_id IS NULL
                """, logger: logger)
            try await lin.wants(true)

            try await ming.look(through: resend, "2026-01-12", "07:00")
            let keys = (ming: try await ming.key(), lin: try await ming.key(of: "lin@example.com"))
            #expect(keys.ming != keys.lin)
            let theirs = [mail(key: keys.ming), mail(to: "lin@example.com", key: keys.lin)]
            #expect(inbox.mails.sorted { $0.to > $1.to } == theirs)

            #expect(try await ming.diary.stopMondayEmail(with: try #require(EmailKey(keys.lin))))
            #expect(try await lin.getsIt() == false)
            #expect(try await ming.getsIt() == true)
        }
    }

    /// A week that Claude hasn't put into words is in it only because of the email. The key of the link isn't.
    @Test
    func theDownloadSaysWhenItWasSent() async throws {
        try await withMing { ming, _, resend in
            try await ming.writeAboutSoup()
            try await ming.look(through: resend, "2026-01-12", "07:00")
            let now = try WeekTests.Ming.now("2026-01-12", "08:00")
            let file = try #require(try await ming.diary.everything(in: ming.browser, at: now))
            #expect(file.contains(#""emailed_at": "2026-01-12T"#))
            let key = try await ming.key()
            #expect(!file.contains(key))
        }
    }

    // MARK: When Resend doesn't take it

    /// Nothing is wrong with the email itself, so it comes once Resend answers, or once Zoe has put things right.
    @Test(arguments: [
        (429, "rate_limit_exceeded"), (429, "daily_quota_exceeded"), (500, "application_error"),
        (503, "service_unavailable"), (401, "validation_error"), (403, "validation_error"),
    ])
    func itComesLater(status: Int, name: String) async throws {
        try await withMing(.refuses(status: status, name: name)) { ming, inbox, resend in
            try await ming.writeAboutSoup()
            for clock in ["07:00", "07:10"] { try await ming.look(through: resend, "2026-01-12", clock) }
            #expect(inbox.tries == 2 && inbox.mails == [])
            inbox.recover()
            for clock in ["07:20", "07:30"] { try await ming.look(through: resend, "2026-01-12", clock) }
            #expect(inbox.tries == 3 && inbox.mails.count == 1)
        }
    }

    /// The same email would be refused each time.
    @Test(arguments: [
        (400, "validation_error"), (409, "invalid_idempotent_request"), (422, "missing_required_field"),
    ])
    func orItIsNotSentAgain(status: Int, name: String) async throws {
        try await withMing(.refuses(status: status, name: name)) { ming, inbox, resend in
            try await ming.writeAboutSoup()
            try await ming.look(through: resend, "2026-01-12", "07:00")
            inbox.recover()
            try await ming.look(through: resend, "2026-01-12", "07:10")
            #expect(inbox.tries == 1 && inbox.mails == [])
        }
    }

    /// We don't know whether it arrived, so we send it once more, and Resend knows it by its key.
    @Test
    func aLateAnswerBringsNoSecondOne() async throws {
        try await withMing(.answersLate) { ming, inbox, resend in
            try await ming.writeAboutSoup()
            try await ming.look(through: resend, "2026-01-12", "07:00")
            inbox.recover()
            for clock in ["07:10", "07:20"] { try await ming.look(through: resend, "2026-01-12", clock) }
            #expect(inbox.tries == 2 && inbox.mails.count == 1)
        }
    }

    /// Zoe hears what she can put right, but never whose email it was.
    @Test
    func theLogHasNoAddress() async throws {
        try await withMing(.refuses(status: 429, name: "daily_quota_exceeded")) { ming, inbox, resend in
            try await ming.writeAboutSoup()
            let log = Log()
            try await ming.look(through: resend, "2026-01-12", "07:00", log: log)
            #expect(log.text.contains("Could not send an email"))
            #expect(log.text.contains("Resend answered 429, daily_quota_exceeded"))
            inbox.recover()
            try await ming.look(through: resend, "2026-01-12", "07:10", log: log)
            #expect(log.text.contains("Sent an email"))
            let key = try await ming.key()
            #expect(!log.text.contains("example.com") && !log.text.contains(key))
        }
    }

    @Test
    func whatZoeHears() {
        struct TookTooLong: Error {}
        let hers: [ResendProblem] = [
            .refused(status: 401, name: "validation_error"), .refused(status: 403, name: "validation_error"),
            .refused(status: 422, name: nil), .refused(status: 429, name: "daily_quota_exceeded"),
        ]
        let nobodys: [any Error] = [
            ResendProblem.refused(status: 429, name: "rate_limit_exceeded"),
            ResendProblem.refused(status: 500, name: nil), TookTooLong(),
        ]
        #expect(hers.allSatisfy(ResendProblem.isOursToFix) && !nobodys.contains(where: ResendProblem.isOursToFix))
        #expect(ResendProblem.reason(for: hers[2]) == "Resend answered 422")
        let odd = ResendProblem.refused(status: 400, name: "to ming@a.ca")
        #expect(ResendProblem.reason(for: odd) == "Resend answered 400")
        #expect(ResendProblem.reason(for: TookTooLong()) == "TookTooLong")
    }

    /// What goes over the line, letter by letter. In another order, a second try would be another email.
    @Test
    func whatResendGets() async throws {
        let inbox = StandInResend()
        try await inbox.run { resend in
            let email = Email(to: "a@b.ca", subject: "C", text: "D", headers: ["F": "2", "E": "1"])
            try await resend.send(email, once: "key")
            #expect(
                inbox.bodies == [
                    #"{"from":"Bowl & Page <privacy@bowlandpage.com>","headers":{"E":"1","F":"2"},"#
                        + #""subject":"C","text":"D","to":"a@b.ca"}"#
                ])
            let stranger = Resend(key: "re_another", address: resend.address)
            await #expect(throws: ResendProblem.refused(status: 401, name: "validation_error")) {
                try await stranger.send(email, once: "another key")
            }
        }
    }

    // MARK: Turning it on, and the link that turns it off

    @Test
    func theLinkStopsItWithoutSigningIn() async throws {
        let ming = GoogleAccount(id: "1001", email: "ming@example.com")
        let resend = Resend(key: "re_made-up", address: "http://localhost:1")
        try await withGoogle(resend: resend) { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            browser.session = try await browser.write("Toast", start: Start(), in: client).session
            _ = try await browser.signIn(as: ming, at: google, in: client)
            let mings = browser
            func getsIt(_ change: String? = nil) async throws -> Bool? {
                struct Settings: Decodable { var mondayEmail: Bool? }
                let method: HTTPRequest.Method = change == nil ? .get : .patch
                let reply = try await mings.ask(method, "/api/settings", body: change, in: client)
                #expect(reply.status == .ok)
                return try JSONDecoder().decode(Settings.self, from: Data(reply.text.utf8)).mondayEmail
            }
            #expect(try await getsIt() == false)
            #expect(try await getsIt(#"{"mondayEmail": true}"#) == true)
            #expect(try await getsIt(#"{"timeZone": "GMT"}"#) == true)

            let users = try await everyRow(of: "users", config: config)
            let key = String(try #require(users.firstMatch(of: /"monday_email_key":"([a-z0-9]{16})"/)).1)
            // No cookie, and nothing says that a page of ours has asked. That is how a mail program does it.
            func stop(_ key: String, _ method: HTTPRequest.Method = .post) async throws -> HTTPResponse.Status {
                try await client.execute(
                    uri: "/emails/stop/\(key)", method: method,
                    headers: [.contentType: "application/x-www-form-urlencoded"],
                    body: ByteBuffer(string: "List-Unsubscribe=One-Click")
                ) { $0.status }
            }
            // Only looking at the page changes nothing, nor does a key that is nobody's.
            #expect(try await stop(key, .get) == .ok)
            #expect(try await stop(key, .head) == .ok)
            #expect(try await stop(EmailKey().text) == .notFound)
            #expect(try await stop("something-else") == .notFound)
            #expect(try await getsIt() == true)

            #expect(try await stop(key) == .ok)
            #expect(try await getsIt() == false)
            #expect(try await stop(key) == .ok)
            #expect(try await getsIt(#"{"mondayEmail": true}"#) == true)
            #expect(try await stop(key) == .ok)
            #expect(try await getsIt() == false)
        }
    }

    /// Without a key of Resend, Settings has nothing to turn on.
    @Test
    func withoutAKeyNothingOffersIt() async throws {
        try await withGoogle { client, config, google in
            var browser = Browser(invite: try await newCode(["Ming"], config: config))
            _ = try await browser.signIn(as: .init(id: "1001", email: "ming@example.com"), at: google, in: client)
            let reply = try await browser.ask(.get, "/api/settings", in: client)
            #expect(reply.status == .ok && !reply.text.contains("mondayEmail"))
        }
    }
}

extension WeekTests.Ming {
    fileprivate func wants(_ isOn: Bool) async throws {
        #expect(try await getsIt(after: .init(mondayEmail: isOn)) == isOn)
    }

    /// What Settings says about it.
    fileprivate func getsIt(after change: SettingsChange = .init()) async throws -> Bool? {
        try await diary.settings(in: browser, changing: change, at: Self.now("2026-01-12", "06:00"))?.getsMondayEmail
    }

    fileprivate func writeAboutRice(_ dates: String...) async throws {
        for date in dates { try await write("rice at noon", date, "13:00") }
    }

    /// The secret part of the link.
    fileprivate func key(of address: String = "ming@example.com") async throws -> String {
        try await diary.postgres.query(
            "SELECT monday_email_key FROM users WHERE email = \(address)", logger: diary.logger
        ).collect()[0].decode(String.self)
    }

    /// Runs the job once.
    fileprivate func look(through resend: Resend, _ date: String, _ clock: String, log: Log? = nil) async throws {
        let now = try Self.now(date, clock), handlers = try Handlers.forTests(diary: diary)
        let diary = DatabaseDiary(
            postgres: diary.postgres, logger: log?.logger ?? diary.logger, table: diary.table, hidden: diary.hidden,
            trialEntries: 20)
        let emails = MondayEmails(
            diary: diary, words: handlers.replies.email, siteAddress: "https://bowlandpage.test",
            isReady: { handlers.shown($0).counts != nil }, send: { try await resend.send($0, once: $1) }, now: { now })
        await MondayMorning(diary: diary, writer: nil, messages: nil, emails: emails, now: { now }).lookAtLastWeek()
    }
}
