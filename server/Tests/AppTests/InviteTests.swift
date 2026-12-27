import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App

/// From the command to the page a friend opens. Those with a site need a real PostgreSQL.
@Suite
struct InviteTests {
    private let logger = Logger(label: "invite-tests")
    private let ming = ["Ming", "--line", "You always get the noodles.", "--foods", "noodles, eggs"]

    // MARK: Opening a link

    /// A chat app opens it first, to make the preview.
    @Test
    func aLinkWorksHoweverOftenItIsOpened() async throws {
        try await withSite { client, config in
            let code = try await newCode(ming, config: config)
            for _ in 1...2 {
                let page = try await open("/invite/\(code)", in: client)
                #expect(page.text.contains(#"property="og:title" content="Ming, Zoe saved you a seat""#))
                #expect(page.text.contains(#"content="https://bowlandpage.test/invite.jpg""#))
                // Otherwise an app would show the preview of the home page.
                #expect(!page.text.contains("og:url") && !page.text.contains("canonical"))
                // It is still the page.
                #expect(page.text.contains(#"<div id="root">"#))
                #expect(page.headers[.init("X-Robots-Tag")!] == "noindex")
                #expect(page.headers[.cacheControl] == "private, no-store")
            }
            let session = try await open("/api/session", invite: code, in: client)
            #expect(
                session.text
                    == #"{"seat":{"foods":["noodles","eggs"],"line":"You always get the noodles.","name":"Ming"},"who":"guest"}"#
            )
        }
    }

    @Test
    func theBrowserRemembersTheInviteFor30Days() async throws {
        try await withSite { client, config in
            let code = try await newCode(["Ming"], config: config)
            let opened = try await open("/invite/\(code)", in: client)
            let asked = try await open("/api/session", invite: code, in: client)
            for cookie in [opened.headers[.setCookie], asked.headers[.setCookie]] {
                let parts = Set(try #require(cookie).split(separator: "; ").map(String.init))
                #expect(parts == ["invite=\(code)", "Max-Age=2592000", "Path=/", "Secure", "HttpOnly", "SameSite=Lax"])
            }
            // Reading the book has nothing to do with it.
            let book = try await open("/api/chapters", invite: code, in: client)
            #expect(book.headers[.setCookie] == nil)
        }
    }

    @Test
    func aNameCannotBreakThePage() async throws {
        try await withSite { client, config in
            let code = try await newCode([#"<script>"Ming" & 'Lin'</script>"#], config: config)
            let page = try await open("/invite/\(code)", in: client)
            #expect(
                page.text.contains(
                    #"content="&lt;script&gt;&quot;Ming&quot; &amp; 'Lin'&lt;/script&gt;, Zoe saved you a seat""#
                )
            )
        }
    }

    @Test
    func aWrongLinkIsThePageForEveryone() async throws {
        try await withSite { client, config in
            let code = try await newCode(["Ming"], config: config)
            let everyones = try await open("/", in: client)
            // One that nobody made, and some that can't be ours.
            for wrong in [InviteCode().text, "zebra", code.uppercased(), code + "2"] {
                let page = try await open("/invite/\(wrong)", invite: code, in: client)
                #expect(page.text == everyones.text)
                #expect(page.headers[.setCookie] == nil)
                let session = try await open("/api/session", invite: wrong, in: client)
                #expect(session.text == #"{"who":"stranger"}"#)
            }
        }
    }

    /// From then on, only the account it belongs to sees the name.
    @Test
    func aTakenSeatDoesNotSayWhoseItIs() async throws {
        try await withSite { client, config in
            let code = try await newCode(ming, config: config)
            try await withClient(databaseConfiguration(from: config.scoped(to: "database"))) { postgres in
                // On trial, the link still works.
                try await postgres.query(
                    """
                    INSERT INTO users (invite_id, time_zone, expires_at)
                    SELECT id, 'America/Toronto', now() + interval '7 days' FROM invites
                    """,
                    logger: logger
                )
                let onTrial = try await open("/invite/\(code)", in: client)
                #expect(onTrial.text.contains("Ming"))

                try await postgres.query(
                    "INSERT INTO users (invite_id, google_id, time_zone) SELECT id, '1', 'America/Toronto' FROM invites",
                    logger: logger
                )
            }
            let everyones = try await open("/", in: client)
            let page = try await open("/invite/\(code)", in: client)
            #expect(page.text == everyones.text)
            #expect(page.headers[.setCookie]?.contains(code) == true)
            let session = try await open("/api/session", invite: code, in: client)
            #expect(session.text == #"{"who":"taken"}"#)
        }
    }

    // MARK: The command

    @Test
    func theLineAndTheFoodsCanBeLeftOut() throws {
        #expect(try Invite(arguments: [" Ming "], table: table) == Invite(name: "Ming"))
        #expect(
            try Invite(arguments: ["Ming Li", "--foods", "eggs"], table: table)
                == Invite(name: "Ming Li", foods: ["eggs"])
        )
    }

    @Test(arguments: [
        ([], "Who is it for?"),
        ([" "], "Who is it for?"),
        (["--line", "Hello"], "Who is it for?"),
        (["Ming", "Li"], "I don't understand \"Li\""),
        (["Ming", "--line"], "I don't understand \"--line\""),
        (["Ming", "--foods", "eggs,pizza"], "\"pizza\" isn't on the table. These are: noodles, eggs, fish, rice, nuts."),
        (["Ming", "--foods", "noodles,eggs,fish,rice,nuts"], "Up to four foods"),
        (["Ming", "--foods", "eggs,eggs"], "Up to four foods"),
    ] as [([String], String)])
    func aMistakeInTheCommandSaysWhatToDo(arguments: [String], expected: String) throws {
        let mistake = #expect(throws: InviteMistake.self) {
            try Invite(arguments: arguments, table: table)
        }
        #expect(try #require(mistake).description.contains(expected))
    }

    @Test
    func noTwoCodesAreTheSame() {
        let codes = (1...1000).map { _ in InviteCode() }
        #expect(Set(codes.map(\.text)).count == 1000)
        #expect(codes.allSatisfy { InviteCode($0.text) == $0 })
    }

    // MARK: Helpers

    private let table = ["noodles", "eggs", "fish", "rice", "nuts"]

    /// The whole server, with an empty database and the page before Vite builds it.
    private func withSite(
        _ test: @Sendable (any TestClientProtocol, ConfigReader) async throws -> Void
    ) async throws {
        try await withEmptyDatabase { name in
            let config = testConfig(overrides: [
                "database.name": ConfigValue(.string(name), isSecret: false),
                "content.path": ConfigValue(.string(contentFolder.path()), isSecret: false),
                "page.folder": ConfigValue(.string(repository.appending(path: "web").path()), isSecret: false),
                "site.address": ConfigValue(.string("https://bowlandpage.test"), isSecret: false),
            ])
            try await buildApplication(config: config).test(.router) { client in
                try await test(client, config)
            }
        }
    }

    /// Runs the command, and takes the code out of the link it answers with.
    private func newCode(_ arguments: [String], config: ConfigReader) async throws -> String {
        let answer = try await makeInvite(arguments, config: config)
        let link = try #require(answer.split(separator: "\n").first)
        #expect(link.hasPrefix("https://bowlandpage.test/invite/"))
        return try #require(link.split(separator: "/").last.map(String.init))
    }

    private func open(
        _ address: String, invite: String? = nil, in client: any TestClientProtocol
    ) async throws -> (text: String, headers: HTTPFields) {
        var headers = HTTPFields()
        if let invite {
            headers[.cookie] = "theme=dark; invite=\(invite)"
        }
        return try await client.execute(uri: address, method: .get, headers: headers) { response in
            #expect(response.status == .ok)
            return (String(buffer: response.body), response.headers)
        }
    }
}
