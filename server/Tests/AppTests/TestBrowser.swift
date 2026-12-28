import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// How many rows a table has.
func count(_ table: String, config: ConfigReader) async throws -> Int {
    let logger = Logger(label: "tests")
    return try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
        let rows = try await postgres.query("SELECT count(*) FROM \(unescaped: table)", logger: logger)
        return try await rows.collect()[0].decode(Int.self)
    }
}

/// What is in a table, as one text.
func everyRow(of table: String, config: ConfigReader) async throws -> String {
    let logger = Logger(label: "tests")
    return try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
        let rows = try await postgres.query(
            "SELECT coalesce(string_agg(row_to_json(t)::text, ' '), '') FROM \(unescaped: table) AS t", logger: logger)
        return try await rows.collect()[0].decode(String.self)
    }
}

/// Both ticks, and where the browser is.
struct Start {
    var adult = true
    var ai = true
    var livesIn: String?
}

struct Session: Decodable, Equatable {
    struct Seat: Decodable, Equatable {
        var name: String
        var line: String?
        var foods: [String] = []
    }
    var who: String
    var seat: Seat?
    var left: Int?
    var keptUntil: String?
    var needsTicks: Bool?
    var canSignIn: Bool?
    var isOpen: Bool?
    var suggestsTelegram: Bool?
}

struct Written: Decodable {
    struct NotSaved: Decodable, Equatable {
        struct Link: Decodable, Equatable {
            var to: String
            var name: String
        }
        var reply: String
        var link: Link?
        var offer: String?
    }
    var left: Int?
    var keptUntil: String?
    var notSaved: NotSaved?
}

struct DiaryDay: Decodable, Equatable {
    struct Entry: Decodable, Equatable {
        var id: String
        var words: String
        var time: String
        var state: String
        var help: String?
        var askADoctor: String?
        var foods: [String]?
        var badge: Badge?
        var newFood: NewFood?
        var hidden: HiddenBadge?
        var more: Int?
        var next: NextPage?
    }
    struct NewFood: Decodable, Equatable {
        var id: String
        var name: String
        var fact: String
    }
    struct NextPage: Decodable, Equatable {
        var id: String
        var name: String
        var summary: String
    }
    struct Badge: Decodable, Equatable {
        struct Coloured: Decodable, Equatable {
            struct Source: Decodable, Equatable {
                var name: String
            }
            var date: String
            var lesson: [String]
            var sources: [Source]
            var learned: Place?
        }
        struct Question: Decodable, Equatable {
            struct Choice: Decodable, Equatable {
                var word: String
                var place: Place?
            }
            var id: String
            var text: String
            var choices: [Choice]
        }
        struct Place: Decodable, Equatable {
            var start: Int
            var length: Int
        }
        var id: String
        var question: Question
        var coloured: Coloured?
    }
    var date: String
    var entries: [Entry]
    var isFirst: Bool?
    var stopped: String?
}

struct HiddenBadge: Decodable, Equatable {
    var id: String
    var name: String
    var why: String
}

struct Stickers: Decodable, Equatable {
    struct Coloured: Decodable, Equatable {
        struct Quote: Decodable, Equatable {
            var date: String
            var words: String
        }
        var id: String
        var date: String
        var broughtBy: Quote?
        var hidden: HiddenBadge?
    }
    struct Waiting: Decodable, Equatable {
        struct Meal: Decodable, Equatable {
            var date: String
            var name: String
        }
        var id: String
        var heard: Bool?
        var meal: Meal?
    }
    var coloured: [Coloured] = []
    var waiting: [Waiting] = []
    var leftOut: [String] = []
    var keptUntil: String?
    var stopped: Bool?
}

/// What is only theirs on a page of the book.
struct BookMargin: Decodable, Equatable {
    var latest: Stickers.Coloured.Quote?
    var isMeal: Bool?
    var day: String?
    var time: String?
    var note: String?
}

/// What an answer in the book brings back.
struct BookAnswer: Decodable {
    struct Kept: Decodable, Equatable {
        var date: String
        var until: String?
    }
    var right: Bool
    var kept: Kept?
}

struct Reply: Sendable {
    var status: HTTPResponse.Status
    var text: String
    /// The whole `Set-Cookie`, when there is one.
    var cookie: String? { cookies.first }
    var cookies: [String] = []
    /// Who may keep a copy of it.
    var cacheControl: String?

    var written: Written? { try? JSONDecoder().decode(Written.self, from: Data(text.utf8)) }

    /// Only what the browser sends back.
    var session: String? {
        cookie?.split(separator: ";").first.map { String($0.dropFirst("session=".count)) }
    }
}

/// A browser with its cookies.
struct Browser: Sendable {
    var invite: String?
    var session: String?
    /// Only while someone is at Google.
    var signIn: String?
    /// Where on the internet it is.
    var address: String?

    private func headers(_ others: HTTPFields = [:]) -> HTTPFields {
        var headers = others
        let cookies = [
            invite.map { "invite=\($0)" }, session.map { "session=\($0)" }, signIn.map { "sign-in=\($0)" },
        ].compactMap(\.self)
        if !cookies.isEmpty {
            headers[.cookie] = cookies.joined(separator: "; ")
        }
        headers[.init("do-connecting-ip")!] = address
        return headers
    }

    func write(
        _ words: String, id: UUID = UUID(), start: Start? = nil, saveAs: String? = nil,
        from page: HTTPFields = fromOurPage, in client: any TestClientProtocol
    ) async throws -> Reply {
        struct Body: Encodable {
            struct Start: Encodable {
                var adult: Bool
                var ai: Bool
                var timeZone = "America/Toronto"
                var livesIn: String?
            }
            var id: String
            var words: String
            var start: Start?
            var saveAs: String?
        }
        let body = Body(
            id: id.uuidString,
            words: words,
            start: start.map { Body.Start(adult: $0.adult, ai: $0.ai, livesIn: $0.livesIn) },
            saveAs: saveAs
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
                cookies: response.headers[values: .setCookie]
            )
        }
    }

    /// Any address, with a body in JSON.
    func ask(
        _ method: HTTPRequest.Method, _ uri: String, body: String? = nil, in client: any TestClientProtocol
    ) async throws -> Reply {
        try await client.execute(
            uri: uri, method: method, headers: headers(fromOurPage), body: body.map { ByteBuffer(string: $0) }
        ) { response in
            Reply(
                status: response.status,
                text: String(buffer: response.body),
                cookies: response.headers[values: .setCookie],
                cacheControl: response.headers[.cacheControl]
            )
        }
    }

    /// Answers the question of a section in the book, and keeps the cookie that may come back.
    mutating func answerInTheBook(
        _ section: String, _ choice: String, in client: any TestClientProtocol
    ) async throws -> BookAnswer {
        let body = """
            {"badge": "\(section)", "choice": "\(choice)", "timeZone": "America/Toronto"}
            """
        let reply = try await ask(.post, "/api/answers", body: body, in: client)
        #expect(reply.status == .ok)
        if let cookie = reply.cookie { keep(cookie) }
        return try JSONDecoder().decode(BookAnswer.self, from: Data(reply.text.utf8))
    }

    func stickers(in client: any TestClientProtocol) async throws -> Stickers {
        let reply = try await ask(.get, "/api/badges", in: client)
        #expect(reply.status == .ok)
        return try JSONDecoder().decode(Stickers.self, from: Data(reply.text.utf8))
    }

    /// Without the hidden badges, which come with nearly everything. `HiddenBadgesTests` is about them.
    func fromTheBook(in client: any TestClientProtocol) async throws -> Stickers {
        var stickers = try await stickers(in: client)
        stickers.coloured.removeAll { $0.hidden != nil }
        return stickers
    }

    /// The days with one of the 36 foods, as the back of the book lists them.
    func days(with food: String, in client: any TestClientProtocol) async throws -> [Stickers.Coloured.Quote] {
        let reply = try await ask(.get, "/api/foods/\(food)", in: client)
        #expect(reply.status == .ok)
        return try JSONDecoder().decode([Stickers.Coloured.Quote].self, from: Data(reply.text.utf8))
    }

    func margin(of section: String, in client: any TestClientProtocol) async throws -> BookMargin {
        let reply = try await ask(.get, "/api/margins/\(section)", in: client)
        #expect(reply.status == .ok && reply.cacheControl == "private, no-store")
        return try JSONDecoder().decode(BookMargin.self, from: Data(reply.text.utf8))
    }

    func write(
        _ note: String, inMarginOf section: String, in client: any TestClientProtocol
    ) async throws -> HTTPResponse.Status {
        let body = String(decoding: try JSONEncoder().encode(["note": note]), as: UTF8.self)
        return try await ask(.patch, "/api/margins/\(section)", body: body, in: client).status
    }

    /// Presses "Continue with Google". Answers with the address there.
    mutating func goToGoogle(in client: any TestClientProtocol) async throws -> String {
        try await follow("/auth/google", fromSite: "same-origin", in: client)
    }

    /// Comes back from Google. Answers with the page they see then.
    mutating func comeBack(_ way: String, in client: any TestClientProtocol) async throws -> String {
        try await follow(way, fromSite: "cross-site", in: client)
    }

    /// Everything at once, from the button to the page they see at the end.
    mutating func signIn(
        as account: GoogleAccount, at google: StandInGoogle, in client: any TestClientProtocol
    ) async throws -> String {
        try await comeBack(google.choose(account, at: goToGoogle(in: client)), in: client)
    }

    private mutating func follow(
        _ address: String, fromSite site: String, in client: any TestClientProtocol
    ) async throws -> String {
        let headers = headers([.init("Sec-Fetch-Site")!: site])
        let (next, cookies) = try await client.execute(uri: address, method: .get, headers: headers) { response in
            #expect(response.status == .found)
            #expect(response.headers[.cacheControl] == "private, no-store")
            return (response.headers[.location], response.headers[values: .setCookie])
        }
        for cookie in cookies { keep(cookie) }
        return try #require(next)
    }

    /// Does what a `Set-Cookie` says.
    mutating func keep(_ cookie: String) {
        #expect(cookie.contains("; HttpOnly") && cookie.contains("; SameSite=Lax") && cookie.contains("; Secure"))
        let pair = cookie.prefix { $0 != ";" }.split(separator: "=", maxSplits: 1).map(String.init)
        let value = cookie.contains("Max-Age=0") ? nil : pair.last
        switch pair.first {
        case "invite": invite = value
        case "session": session = value
        case "sign-in": signIn = value
        default: Issue.record("Another cookie: \(pair)")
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
