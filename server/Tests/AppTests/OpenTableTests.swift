import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// Once Zoe opens the site to everyone, nobody needs an invite. One of hers still brings its name tag.
@Suite
struct OpenTableTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")
    private let start = Start(livesIn: "canada")

    /// The whole way, from the table to a second visit.
    @Test
    func someoneWithoutAnInviteKeepsTheirDiary() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            let home = try await client.execute(uri: "/", method: .get) { String(buffer: $0.body) }
            #expect(home.contains("Every bowl has a page") && !home.contains("friends"))
            var browser = Browser()
            let new = Session(who: "guest", left: 3, canSignIn: true, isOpen: true)
            #expect(try await browser.session(in: client) == new)
            browser.session = try await browser.write("Noodle soup", start: start, in: client).session
            let onTrial = try await browser.session(in: client)
            #expect(onTrial.who == "trial" && onTrial.left == 2 && onTrial.keptUntil != nil)
            for (words, left) in [("Toast", 1), ("Tea", 0)] {
                #expect(try await browser.write(words, in: client).written?.left == left)
            }
            let fourth = try await browser.write("Rice", in: client)
            #expect(fourth.status == .conflict && fourth.text == #"{"why":"trial_full"}"#)

            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/today?google=welcome&entries=3")
            let member = Session(who: "member", canSignIn: true, isOpen: true)
            #expect(try await browser.session(in: client) == member)
            #expect(try await browser.write("Rice", in: client).status == .ok)

            var computer = Browser()
            #expect(try await computer.signIn(as: ming, at: google, in: client) == "/today")
            let days = try #require(try await computer.days(in: client))
            #expect(days.flatMap(\.entries).map(\.words) == ["Noodle soup", "Toast", "Tea", "Rice"])
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func signingInComesBeforeWriting() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            var browser = Browser()
            let page = try await browser.signIn(as: ming, at: google, in: client)
            #expect(page == "/today")
            let member = Session(who: "member", needsTicks: true, canSignIn: true, isOpen: true)
            #expect(try await browser.session(in: client) == member)
            #expect(try await browser.write("Toast", start: Start(), in: client).status == .forbidden)
            #expect(try await count("entries", config: config) == 0)
            #expect(try await browser.write("Toast", start: start, in: client).status == .ok)
        }
    }

    /// With the same link, too.
    @Test
    func everyBrowserHasThreeOfItsOwn() async throws {
        try await withSite(isOpen: true) { client, config in
            let link = try await newCode(["Ming"], config: config)
            for invite in [nil, nil, link, link] {
                var browser = Browser(invite: invite)
                browser.session = try await browser.write("Oatmeal", start: start, in: client).session
                #expect(try await browser.session(in: client).left == 2)
                // Two are left, and five arrive together.
                let writer = browser
                let replies = try await together(5) { try await writer.write("Coffee \($0)", in: client) }
                #expect(replies.count { $0.status == .ok } == 2 && replies.count { $0.status == .conflict } == 3)
                #expect(try await browser.session(in: client).left == 0)
                #expect(try await browser.days(in: client)?.flatMap(\.entries).count == 3)
            }
            #expect(try await count("users", config: config) == 4)
        }
    }

    @Test
    func pressingTwiceSavesOneEntry() async throws {
        try await withSite(isOpen: true) { client, config in
            let browser = Browser()
            let id = UUID()
            let start = start
            let replies = try await together(5) { _ in
                try await browser.write("Oatmeal", id: id, start: start, in: client)
            }
            #expect(replies.allSatisfy { [.ok, .accepted].contains($0.status) && $0.written?.left == 2 })
            // Our answer can get lost on the way, so each one has a key.
            for reply in replies {
                let days = try await Browser(session: reply.session).days(in: client)
                #expect(days?.flatMap(\.entries).map(\.words) == ["Oatmeal"])
            }
            #expect(try await count("users", config: config) == 1)

            // It takes the same words with the same id to get another key.
            #expect(try await browser.write("Toast", id: id, start: start, in: client).status == .badRequest)
            _ = try await browser.write("Oatmeal", start: start, in: client)
            #expect(try await count("users", config: config) == 2)
        }
    }

    @Test
    func aTakenSeatKeepsNobodyOut() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            let invite = try await newCode(["Ming", "--line", "I saved you a seat."], config: config)
            var phone = Browser(invite: invite)
            let seat = Session.Seat(name: "Ming", line: "I saved you a seat.")
            #expect(try await phone.session(in: client).seat == seat)
            // Somebody else has the link, and writes first.
            var early = Browser(invite: invite)
            early.session = try await early.write("Toast", start: start, in: client).session
            _ = try await phone.signIn(as: ming, at: google, in: client)
            #expect(try await phone.session(in: client).seat == seat)

            // From now on it's Ming's, so nobody else sees the name.
            var late = Browser(invite: invite)
            let new = Session(who: "guest", left: 3, canSignIn: true, isOpen: true)
            #expect(try await late.session(in: client) == new)
            late.session = try await late.write("Tea", start: start, in: client).session
            #expect(try await early.write("Rice", in: client).written?.left == 1)
            for (browser, number, entries) in [(early, "2", 2), (late, "3", 1)] {
                var browser = browser
                let account = GoogleAccount(id: number, email: nil)
                let page = try await browser.signIn(as: account, at: google, in: client)
                #expect(page == "/today?google=welcome&entries=\(entries)")
                let member = Session(who: "member", canSignIn: true, isOpen: true)
                #expect(try await browser.session(in: client) == member)
            }
            #expect(try await count("users WHERE google_id IS NOT NULL", config: config) == 3)
            #expect(try await count("users WHERE invite_id IS NOT NULL", config: config) == 1)
        }
    }

    @Test
    func stickersComeAlongWithoutAnInvite() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            var reader = Browser()
            _ = try await reader.answerInTheBook("grain-foods", "tortilla", in: client)
            #expect(try await reader.session(in: client).who == "guest")
            #expect(try await reader.signIn(as: ming, at: google, in: client) == "/today")
            let stickers = try await reader.fromTheBook(in: client)
            #expect(stickers.coloured.map(\.id) == ["grain-foods"] && stickers.keptUntil == nil)
            #expect(try await count("users", config: config) == 1)
        }
    }

    // MARK: At the same moment

    @Test
    func oneAccountMakesOneDiary() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            let sessions = try await together(6) { [ming] _ in
                var browser = Browser()
                let page = try await browser.signIn(as: ming, at: google, in: client)
                #expect(page == "/today")
                return browser.session
            }
            for session in sessions {
                #expect(try await Browser(session: session).session(in: client).who == "member")
            }
            #expect(try await count("users", config: config) == 1)
        }
    }

    @Test
    func oneTrialGoesToOneAccount() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            var trial = Browser()
            trial.session = try await trial.write("Toast", start: start, in: client).session
            let onTrial = trial
            let words = try await together(6) { number in
                var tab = onTrial
                _ = try await tab.signIn(as: GoogleAccount(id: "\(number)", email: nil), at: google, in: client)
                return try await tab.days(in: client)?.flatMap(\.entries).map(\.words) ?? []
            }
            #expect(words.count { $0 == ["Toast"] } == 1 && words.count { $0.isEmpty } == 5)
            #expect(try await count("users WHERE google_id IS NOT NULL", config: config) == 6)
            #expect(try await count("users", config: config) == 6)
        }
    }

    /// One tab writes while the other signs in to the diary they have. Whatever we call saved is in there.
    @Test
    func nothingGetsLostWhileTheySignIn() async throws {
        try await withGoogle(isOpen: true) { client, config, google in
            var first = Browser()
            _ = try await first.signIn(as: lin, at: google, in: client)
            for round in 1...5 {
                var trial = Browser()
                trial.session = try await trial.write("Toast \(round)", start: start, in: client).session
                let onTrial = trial
                let saved = try await together(3) { [lin] number in
                    if number == 1 {
                        var tab = onTrial
                        _ = try await tab.signIn(as: lin, at: google, in: client)
                        return ""
                    }
                    let words = "Tea \(round) \(number)"
                    let reply = try await onTrial.write(words, start: Start(livesIn: "canada"), in: client)
                    #expect([.ok, .accepted, .forbidden].contains(reply.status))
                    // Without the key that was just taken away, it's a trial of its own.
                    return reply.status == .forbidden || reply.session != nil ? "" : words
                }
                let diary = try #require(try await first.days(in: client)).flatMap(\.entries).map(\.words)
                #expect(diary.contains("Toast \(round)"))
                #expect(saved.allSatisfy { $0.isEmpty || diary.contains($0) })
            }
        }
    }

    // MARK: Zoe

    @Test
    func sheOnlyHearsAboutHerFriends() async throws {
        try await withDiary { diary, invite in
            var diary = diary
            diary.isOpen = true
            #expect(try await whoSitsDown(with: invite, in: diary) == "Ming")
            #expect(try await whoSitsDown(with: nil, in: diary) == nil)
            // From now on, whoever else has the link isn't Ming.
            _ = try await diary.signIn(ming, in: nil, with: invite, at: .now)
            #expect(try await whoSitsDown(with: invite, in: diary) == nil)
        }
    }

    private func whoSitsDown(with invite: InviteCode?, in diary: DatabaseDiary) async throws -> String? {
        let saved = try await diary.save(Writing(words: "soup", invite: invite, tickedIn: .gmt), at: .now)
        guard case .written(_, _, _, let satDown) = saved else {
            Issue.record("Not saved: \(saved)")
            return nil
        }
        return satDown
    }
}
