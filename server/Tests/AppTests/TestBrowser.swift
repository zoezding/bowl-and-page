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

/// Both ticks, and where the browser is.
struct Start {
    var adult = true
    var ai = true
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
        var foods: [String]?
        var badge: Badge?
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

struct Reply: Sendable {
    var status: HTTPResponse.Status
    var text: String
    /// The whole `Set-Cookie`, when there is one.
    var cookie: String? { cookies.first }
    var cookies: [String] = []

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

    private func headers(_ others: HTTPFields = [:]) -> HTTPFields {
        var headers = others
        let cookies = [
            invite.map { "invite=\($0)" }, session.map { "session=\($0)" }, signIn.map { "sign-in=\($0)" },
        ].compactMap(\.self)
        if !cookies.isEmpty {
            headers[.cookie] = cookies.joined(separator: "; ")
        }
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
            }
            var id: String
            var words: String
            var start: Start?
            var saveAs: String?
        }
        let body = Body(
            id: id.uuidString,
            words: words,
            start: start.map { Body.Start(adult: $0.adult, ai: $0.ai) },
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
                cookies: response.headers[values: .setCookie]
            )
        }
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
