import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// A has written something. B tries every address of the API, and gets nothing of it.
@Suite
struct OnlyTheirOwnThingsTests {
    /// What B asks at an address.
    private enum Line {
        /// The answer has nothing to do with whoever asks, so A gets the same one.
        case sameForEveryone(String, body: String? = nil)
        /// The answer is about whoever asks.
        case aboutThemselves(String)
        /// B names something of A's, and is refused.
        case namesSomethingOfA(String, body: String? = nil)
    }

    /// Every address of `openapi.yaml` needs a line here. One that takes the id of something people
    /// have, such as an entry, gets the one of A.
    private func lines(entryOfA: UUID) -> [String: Line] {
        let entry = """
            {"id": "\(entryOfA)", "words": "Toast", "start": {"adult": true, "ai": true, "timeZone": "GMT"}}
            """
        let answer = """
            {"badge": "the-route", "choice": "small intestine", "entry": "\(entryOfA)"}
            """
        return [
            "GET /health": .sameForEveryone("/health"),
            "GET /api/session": .aboutThemselves("/api/session"),
            "POST /api/entries": .namesSomethingOfA("/api/entries", body: entry),
            "PATCH /api/entries/{id}": .namesSomethingOfA("/api/entries/\(entryOfA)", body: #"{"words": "Toast"}"#),
            "DELETE /api/entries/{id}": .namesSomethingOfA("/api/entries/\(entryOfA)"),
            "GET /api/days": .aboutThemselves("/api/days"),
            // The day A wrote on, where A is.
            "GET /api/days/{date}": .aboutThemselves("/api/days/\(day(of: .now, in: timeZone(ofBrowser: "America/Toronto")))"),
            "GET /api/badges": .aboutThemselves("/api/badges"),
            "PATCH /api/badges/{id}": .aboutThemselves("/api/badges/noodles"),
            "GET /api/challenges": .aboutThemselves("/api/challenges"),
            "POST /api/challenges/{chapter}": .aboutThemselves("/api/challenges/0"),
            "PATCH /api/challenges/{chapter}": .aboutThemselves("/api/challenges/0"),
            "POST /api/challenges/{chapter}/answers": .aboutThemselves("/api/challenges/0/answers"),
            "GET /api/settings": .aboutThemselves("/api/settings"),
            "PATCH /api/settings": .aboutThemselves("/api/settings"),
            "POST /api/telegram": .aboutThemselves("/api/telegram"),
            "DELETE /api/telegram": .aboutThemselves("/api/telegram"),
            "GET /api/export": .aboutThemselves("/api/export"),
            "DELETE /api/account": .aboutThemselves("/api/account"),
            "GET /api/chapters": .sameForEveryone("/api/chapters"),
            "GET /api/foods": .sameForEveryone("/api/foods"),
            "GET /api/foods/{id}": .aboutThemselves("/api/foods/noodles"),
            "GET /api/sections/{section}": .sameForEveryone("/api/sections/grain-foods"),
            "GET /api/animations/{section}": .sameForEveryone("/api/animations/grain-foods"),
            "GET /api/margins/{section}": .aboutThemselves("/api/margins/water"),
            "PATCH /api/margins/{section}": .aboutThemselves("/api/margins/water"),
            // The week A wrote in.
            "GET /api/weeks/{date}": .aboutThemselves("/api/weeks/\(day(of: .now, in: timeZone(ofBrowser: "America/Toronto")))"),
            "POST /api/weeks/{date}": .aboutThemselves("/api/weeks/\(day(of: .now, in: timeZone(ofBrowser: "America/Toronto")))"),
            "PATCH /api/weeks/{date}": .aboutThemselves("/api/weeks/\(day(of: .now, in: timeZone(ofBrowser: "America/Toronto")))"),
            "POST /api/weeks/{date}/headline":
                .aboutThemselves("/api/weeks/\(day(of: .now, in: timeZone(ofBrowser: "America/Toronto")))/headline"),
            // Without an entry, it is a question of the book and names nobody. That is in `StickerTests`.
            "POST /api/answers": .namesSomethingOfA("/api/answers", body: answer),
        ]
    }

    @Test
    func everyAddressHasALine() throws {
        let yaml = try String(contentsOf: repository.appending(path: "openapi.yaml"), encoding: .utf8)
        var addresses: Set<String> = []
        var path = ""
        for line in yaml.split(separator: "\n") {
            if let match = line.wholeMatch(of: /^  (\/.*):/) {
                path = String(match.1)
            } else if let match = line.wholeMatch(of: /^    (get|post|put|patch|delete):/) {
                addresses.insert("\(match.1.uppercased()) \(path)")
            }
        }
        #expect(addresses == Set(lines(entryOfA: UUID()).keys))
    }

    @Test
    func nobodyGetsAnythingOfSomeoneElse() async throws {
        try await withSite { client, config in
            let words = "zebra soup under a purple moon"
            let entry = UUID()
            let link = try await newCode(["Ming", "--line", "You always get the noodles."], config: config)
            var a = Browser(invite: link)
            a.session = try await a.write(words, id: entry, start: Start(), in: client).session
            try await bring("the-route", to: entry, config: config)
            let meal = UUID()
            try await run(
                """
                INSERT INTO meals (id, entry_id, position, dish, dish_is_plural, eaten_at, time_zone, day)
                SELECT \(meal), id, 1, '', false, written_at, time_zone, day FROM entries WHERE id = \(entry)
                """, config: config)
            try await run(
                "INSERT INTO meal_foods (meal_id, position, food, words) VALUES (\(meal), 1, 'noodles', 'soup')",
                config: config)
            #expect(try await a.days(with: "noodles", in: client).map(\.words) == [words])
            #expect(try await a.answerInTheBook("water", "cucumber", in: client).kept != nil)
            let diary = try #require(try await a.days(in: client))
            #expect(diary.first?.entries.map(\.id) == [entry.uuidString.lowercased()])

            // Whoever has the link may see the name tag, but not the diary.
            let diaryOfA = [words, "zebra", entry.uuidString.lowercased()]
            let allOfA = diaryOfA + ["Ming", "You always get the noodles."]

            var friend = Browser(invite: try await newCode(["Lin"], config: config))
            friend.session = try await friend.write("Toast", start: Start(), in: client).session
            let secondPhone = Browser(invite: link)
            var secondDiary = secondPhone
            secondDiary.session = try await secondDiary.write("Toast", start: Start(), in: client).session

            for (b, secrets) in [
                (friend, allOfA), (Browser(), allOfA), (secondPhone, diaryOfA), (secondDiary, diaryOfA),
            ] {
                try await expectNothing(of: a, saying: secrets, entry: entry, for: b, in: client)
            }
            // B's tries left nothing behind, and A still has everything.
            #expect(try await a.days(in: client) == diary)
            let stickers = try await a.fromTheBook(in: client)
            #expect(stickers.coloured.map(\.id) == ["water"] && stickers.waiting.map(\.id) == ["the-route"])
            #expect(try await count("entries", config: config) == 3)
            #expect(try await count("users", config: config) == 3)
            #expect(try await count("answers", config: config) == 0)

            // After the seven days, A's own cookie opens nothing either.
            try await run("UPDATE users SET expires_at = now()", config: config)
            let tooLate = Browser(session: a.session)
            try await expectNothing(of: a, saying: allOfA, entry: entry, for: tooLate, in: client)
        }
    }

    /// Our bot in Telegram has no addresses, but commands. Someone else sends each of them.
    @Test(.timeLimit(.minutes(1)))
    func noCommandOfTheBotIsAboutSomeoneElse() async throws {
        try await withFriendsBot { site in
            let a = try await site.member(.init(id: "1001", email: "ming@example.com"), "Ming", in: 7)
            _ = try await site.member(.init(id: "1002", email: "lin@example.com"), "Lin", in: 8)
            _ = try await site.write("zebra soup under a purple moon", in: 7)
            let diary = try await a.days(in: site.client)
            let notConnected = try Handlers.forTests().replies.telegram.notConnected

            // After `/stop`, the chat of Lin is like any other. So that one comes last.
            let commands = ["/start"] + ToTheBot.commands.keys.filter { $0 != "/stop" }.sorted() + ["/stop"]
            var toLin: [String: String] = [:]
            for command in commands {
                let said = try #require(try await site.send(command, in: 8))
                #expect(said != notConnected && !said.contains("zebra") && !said.contains("Ming"), "\(command)")
                #expect(try await site.send(command, in: 9) == notConnected, "\(command)")
                toLin[command] = said
            }
            // Theirs is the earlier one of the two.
            #expect(toLin["/today"]?.contains("Toast") == true && toLin["/undo"] == "Taken back: “Toast”.")
            #expect(try await a.days(in: site.client) == diary)
            #expect(try await site.send("/today", in: 7)?.contains("zebra soup under a purple moon") == true)
        }
    }

    private func expectNothing(
        of a: Browser, saying secrets: [String], entry: UUID, for b: Browser, in client: any TestClientProtocol
    ) async throws {
        for (address, line) in lines(entryOfA: entry) {
            let method = try #require(HTTPRequest.Method(rawValue: String(address.prefix { $0 != " " })))
            let reply: Reply
            switch line {
            case .sameForEveryone(let uri, let body):
                reply = try await b.ask(method, uri, body: body, in: client)
                let forA = try await a.ask(method, uri, body: body, in: client)
                #expect(reply.status == forA.status && reply.text == forA.text, "\(address)")
                #expect(reply.cacheControl != "private, no-store", "\(address)")
            case .aboutThemselves(let uri):
                reply = try await b.ask(method, uri, in: client)
                // Nobody in between keeps a copy.
                #expect(reply.cacheControl == "private, no-store", "\(address)")
            case .namesSomethingOfA(let uri, let body):
                reply = try await b.ask(method, uri, body: body, in: client)
                #expect(reply.status.kind == .clientError, "\(address)")
            }
            for secret in secrets {
                #expect(!reply.text.localizedCaseInsensitiveContains(secret), "\(address)")
            }
            // Nor a key to a diary, except B's own again.
            let keys = (reply.cookie ?? "").matches(of: /session=([^;,]*)/).map { String($0.1) }
            #expect(keys.allSatisfy { $0 == b.session }, "\(address)")
        }
        // The id of a badge is in the whole book, so it can't be one of the secrets.
        let stickers = try await b.fromTheBook(in: client)
        #expect(stickers.coloured == [] && stickers.waiting == [])
    }
}
