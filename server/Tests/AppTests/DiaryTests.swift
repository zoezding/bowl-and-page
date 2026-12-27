import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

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
            #expect(reply.written?.help == nil)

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
            #expect(replies.allSatisfy { $0.status == .ok && $0.written?.left == 2 })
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

            for _ in 1...2 {
                let reply = try await lin.write("Toast", id: id, start: Start(), in: client)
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
            let browser = try browser(await diary.save(soup, at: evening))
            _ = try await diary.save(Writing(words: "Toast", browser: browser), at: night)

            let days = try #require(try await diary.days(in: browser, at: night))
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
            let browser = try browser(await diary.save(first, at: noon(0)))
            for day in [1, 2, 4] {
                _ = try await diary.save(Writing(words: "Day \(day)", browser: browser), at: noon(day))
            }
            // Today is there even when nothing is on it.
            let empty = try #require(try await diary.days(in: browser, at: noon(5)))
            #expect(empty.map(\.date) == ["2026-12-25", "2026-12-24", "2026-12-22", "2026-12-21"])
            #expect(empty[0].entries.isEmpty)

            _ = try await diary.save(Writing(words: "Day 5", browser: browser), at: noon(5))
            let full = try #require(try await diary.days(in: browser, at: noon(5)))
            #expect(full.map { $0.entries.map(\.words) } == [["Day 5"], ["Day 4"], ["Day 2"], ["Day 1"]])
        }
    }

    @Test
    func afterSevenDaysTheLinkStartsOver() async throws {
        try await withDiary { diary, invite in
            let start = Date.now
            let almost = start.addingTimeInterval(7 * 24 * 60 * 60 - 60)
            let after = start.addingTimeInterval(7 * 24 * 60 * 60 + 60)

            let soup = Writing(words: "Soup", invite: invite, tickedIn: .gmt)
            let browser = try browser(await diary.save(soup, at: start))
            #expect(try await diary.trial(in: browser, at: almost) != nil)

            #expect(try await diary.trial(in: browser, at: after) == nil)
            #expect(try await diary.days(in: browser, at: after) == nil)
            let limit = diary.entriesPerInvite
            #expect(try await diary.left(with: invite, at: after) == limit)

            // The old cookie is still there, and the two ticks are needed again.
            var toast = Writing(words: "Toast", browser: browser, invite: invite)
            #expect(try await diary.save(toast, at: after) == .refused(.ticksMissing))
            toast.tickedIn = .gmt
            let again = try self.browser(await diary.save(toast, at: after))
            let days = try #require(try await diary.days(in: again, at: after))
            #expect(days.flatMap(\.entries).map(\.words) == ["Toast"])
        }
    }

    // MARK: Safety

    @Test
    func theMessagesThatCannotWait() throws {
        let safety = try SafetyMessages(folder: contentFolder)
        for message in [safety.emergency, safety.crisis] {
            for words in message.shouldMatch {
                #expect(safety.message(for: words) == message.reply, "\(words)")
            }
            for words in message.shouldNotMatch {
                #expect(safety.message(for: words) == nil, "\(words)")
            }
            #expect(message.phrases.allSatisfy { $0 == $0.lowercased() && !$0.contains("’") })
        }
        #expect(safety.message(for: "I want to die and I can't breathe") == safety.emergency.reply)
    }

    /// The words of the messages are settled in `product/`.
    @Test
    func theMessagesSayWhatTheProductSays() throws {
        let safety = try SafetyMessages(folder: contentFolder)
        let page = try String(contentsOf: repository.appending(path: "product/safety-messages.md"), encoding: .utf8)
            .replacing("**", with: "")
        for message in [safety.emergency, safety.crisis] {
            let quoted = "> " + message.reply.replacing("\n\n", with: "\n>\n> ")
            #expect(page.contains(quoted), "\(message.reply)")
        }
    }

    @Test
    func anEmergencyIsSavedToo() async throws {
        try await withSite { client, config in
            let ming = Browser(invite: try await newCode(["Ming"], config: config))
            let reply = try await ming.write("Ate peanuts, can’t breathe", start: Start(), in: client)
            #expect(reply.written?.help == "Call 911 or your local emergency number now.")
            #expect(try await count("entries", config: config) == 1)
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
                handlers.diary = DatabaseDiary(postgres: postgres, logger: quiet, entriesPerInvite: 3)
                let app = Application(router: try buildRouter(handlers: handlers), logger: log.logger)
                try await app.test(.live) { client in
                    var ming = Browser(invite: code.text)
                    let reply = try await ming.write(sentence, start: Start(), in: client)
                    #expect(reply.status == .ok)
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
    }

    // MARK: Helpers

    /// The diary without the rest of the server, so a test can say what time it is.
    private func withDiary(_ test: (DatabaseDiary, InviteCode) async throws -> Void) async throws {
        try await withEmptyDatabase { name in
            var configuration = try testDatabase()
            configuration.database = name
            try await withClient(configuration) { postgres in
                try await setUpTables(in: postgres, logger: logger)
                let code = InviteCode()
                try await postgres.save(Invite(name: "Ming"), under: code, logger: logger)
                try await test(DatabaseDiary(postgres: postgres, logger: logger, entriesPerInvite: 20), code)
            }
        }
    }

    private func browser(_ saved: Saved) throws -> SessionToken {
        guard case .written(_, let browser) = saved else { throw NotWritten() }
        return try #require(browser)
    }

    private struct NotWritten: Error {}

    private func count(_ table: String, config: ConfigReader) async throws -> Int {
        try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
            let rows = try await postgres.query("SELECT count(*) FROM \(unescaped: table)", logger: logger)
            return try await rows.collect()[0].decode(Int.self)
        }
    }

    private func together(
        _ times: Int, _ work: @escaping @Sendable (Int) async throws -> Reply
    ) async throws -> [Reply] {
        try await withThrowingTaskGroup(of: Reply.self) { group in
            for number in 1...times {
                group.addTask { try await work(number) }
            }
            return try await group.reduce(into: []) { $0.append($1) }
        }
    }
}

/// Both ticks, and where the browser is.
private struct Start {
    var adult = true
    var ai = true
}

private struct Session: Decodable, Equatable {
    var who: String
    var left: Int?
    var keptUntil: String?
}

private struct Written: Decodable {
    var left: Int
    var keptUntil: String
    var help: String?
}

private struct DiaryDay: Decodable, Equatable {
    struct Entry: Decodable, Equatable {
        var id: String
        var words: String
        var time: String
    }
    var date: String
    var entries: [Entry]
}

private struct Reply: Sendable {
    var status: HTTPResponse.Status
    var text: String
    /// The whole `Set-Cookie`, when there is one.
    var cookie: String?

    var written: Written? { try? JSONDecoder().decode(Written.self, from: Data(text.utf8)) }

    /// Only what the browser sends back.
    var session: String? {
        cookie?.split(separator: ";").first.map { String($0.dropFirst("session=".count)) }
    }
}

/// A browser with its two cookies.
private struct Browser: Sendable {
    var invite: String?
    var session: String?

    private func headers(_ others: HTTPFields = [:]) -> HTTPFields {
        var headers = others
        let cookies = [invite.map { "invite=\($0)" }, session.map { "session=\($0)" }].compactMap(\.self)
        if !cookies.isEmpty {
            headers[.cookie] = cookies.joined(separator: "; ")
        }
        return headers
    }

    func write(
        _ words: String, id: UUID = UUID(), start: Start? = nil, from page: HTTPFields = fromOurPage,
        in client: any TestClientProtocol
    ) async throws -> Reply {
        struct Body: Encodable {
            struct Start: Encodable {
                var adult: Bool
                var ai: Bool
                var timeZone = "America/Toronto"
            }
            var id: String
            var words: String
            var start: Start?
        }
        let body = Body(
            id: id.uuidString,
            words: words,
            start: start.map { Body.Start(adult: $0.adult, ai: $0.ai) }
        )
        return try await client.execute(
            uri: "/api/entries",
            method: .post,
            headers: headers(page),
            body: ByteBuffer(bytes: try JSONEncoder().encode(body))
        ) { response in
            #expect(response.headers[.cacheControl] == "private, no-store" || response.status == .forbidden)
            return Reply(
                status: response.status,
                text: String(buffer: response.body),
                cookie: response.headers[.setCookie]
            )
        }
    }

    func session(in client: any TestClientProtocol) async throws -> Session {
        try await client.execute(uri: "/api/session", method: .get, headers: headers()) { response in
            #expect(response.headers[.cacheControl] == "private, no-store")
            return try JSONDecoder().decode(Session.self, from: Data(String(buffer: response.body).utf8))
        }
    }

    /// Nil when this browser has no diary.
    func days(in client: any TestClientProtocol) async throws -> [DiaryDay]? {
        try await client.execute(uri: "/api/days", method: .get, headers: headers()) { response in
            guard response.status == .ok else {
                #expect(response.status == .notFound)
                return nil
            }
            return try JSONDecoder().decode([DiaryDay].self, from: Data(String(buffer: response.body).utf8))
        }
    }
}
