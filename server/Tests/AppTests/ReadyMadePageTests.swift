import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// What search engines, chat apps and a browser without JavaScript get. It reads the real `content/`, and
/// `web/index.html` before Vite builds it.
@Suite
struct ReadyMadePageTests {
    @Test
    func everySectionCanBeReadWithoutItsCode() async throws {
        let book = try Book(folder: contentFolder)
        let sections = book.chapters.flatMap(\.sections)
        #expect(sections.count == 47)
        try await withPages { client in
            for id in sections {
                let section = try #require(book.section(id)), lesson = section.lesson
                let page = try await open("/almanac/\(id)", in: client)
                let words = readable(page.text)
                for text in [section.name, lesson.summary, lesson.example.joined(separator: " ")] {
                    #expect(words.contains(text), "\(id)")
                }
                for source in lesson.sources {
                    #expect(words.contains(source.name) && page.text.contains("href=\"\(source.url)\""), "\(id)")
                }
                #expect(words.contains("General knowledge, not medical advice. A dietitian hasn’t reviewed it yet."))
                // Nothing gives the answer away.
                if let hint = lesson.question.example.hint {
                    #expect(!words.contains(hint), "\(id)")
                }
            }
        }
    }

    /// The badge is still in pencil, as on the page behind the link.
    @Test
    func aLinkToASectionShowsItsBadge() async throws {
        let book = try Book(folder: contentFolder)
        try await withPages { client in
            for id in book.chapters.flatMap(\.sections) {
                let page = try await open("/almanac/\(id)", in: client)
                #expect(page.text.contains("content=\"https://bowlandpage.test/badges/outline/\(id).png\""))
                let drawing = contentFolder.appending(path: "badges/outline/\(id).svg").path()
                #expect(FileManager.default.fileExists(atPath: drawing), "\(id)")
            }
            let iron = try await open("/almanac/iron/", in: client)
            for tag in [
                "<title>Iron – Bowl &amp; Page</title>",
                #"<meta property="og:title" content="Iron" />"#,
                #"<meta property="og:description" content="How oxygen gets a ride." />"#,
                #"<meta property="og:url" content="https://bowlandpage.test/almanac/iron" />"#,
                #"<meta name="twitter:card" content="summary" />"#,
            ] {
                #expect(iron.text.contains(tag))
            }
            // Those of the home page are gone.
            #expect(iron.text.components(separatedBy: "og:title").count == 2)
            #expect(!iron.text.contains("preview.jpg"))
        }
    }

    /// Without its code, nobody can tap a word. So what it opens is a link, or stands under the text.
    @Test
    func whatAWordOpensIsThere() async throws {
        try await withPages { client in
            let change = try await open("/almanac/needs-change", in: client)
            #expect(change.text.contains(#"amount of <a href="/almanac/iron">iron</a> goes up by half"#))
            #expect(change.text.contains(#"less <a href="/almanac/energy-helpers">vitamin B12</a> from food"#))
            let supplements = try await open("/almanac/supplements", in: client)
            #expect(supplements.text.contains(#"<a href="https://food-guide.canada.ca/"#))
            let mice = try await open("/almanac/who-was-studied", in: client)
            #expect(mice.text.contains("<dt>mice</dt>\n<dd>Animal studies give ideas to test."))
            let linked = try await open("/almanac/link-or-cause", in: client)
            #expect(linked.text.contains("<dt>may, could</dt>\n<dd>Nothing is settled yet.</dd>"))
            let studies = try await open("/almanac/kinds-of-studies", in: client)
            #expect(studies.text.contains("<h2>About ultra-processed food</h2>"))
            #expect(studies.text.contains(">Food &amp; Nutrition Research, how it is defined, 2025</a>"))
        }
    }

    @Test
    func theHomePageLeadsToEverySection() async throws {
        let book = try Book(folder: contentFolder)
        try await withPages { client in
            let home = try await open("/", in: client)
            #expect(home.text.contains("<h1>Every bowl has a page</h1>"))
            #expect(home.text.contains(#"<meta property="og:title" content="Bowl &amp; Page" />"#))
            for id in book.chapters.flatMap(\.sections) {
                #expect(home.text.contains("<li><a href=\"/almanac/\(id)\">"), "\(id)")
            }
            // An address without words of its own shows these, and says that this is the home page.
            for address in ["/today", "/settings", "/almanac", "/almanac/chapters/2", "/almanac/nothing", "/nowhere"] {
                let page = try await open(address, in: client)
                #expect(page.text == home.text)
                #expect(page.headers[.init("Link")!] == #"<https://bowlandpage.test/>; rel="canonical""#)
            }
        }
    }

    @Test
    func onceEveryoneGetsInItSpeaksOfNoFriends() throws {
        let book = try Book(folder: contentFolder)
        for isOpen in [false, true] {
            let words = try ReadyMadePages(folder: contentFolder, book: book, isOpen: isOpen).home.words
            #expect(words.contains("friends") == !isOpen)
            #expect(words.contains("General knowledge, not medical advice. A dietitian hasn’t reviewed it yet."))
        }
    }

    /// The list for search engines has the home page, the 47 sections and the two privacy pages. Each of them says
    /// that it's the page itself.
    @Test
    func theListForSearchEnginesHasNothingOfAPerson() async throws {
        try await withPages { client in
            let list = try await open("/sitemap.xml", in: client)
            #expect(list.headers[.contentType] == "application/xml; charset=utf-8")
            let site = "https://bowlandpage.test"
            let addresses = list.text.matches(of: /<loc>(.*?)<\/loc>/).map { String($0.1) }
            #expect(Set(addresses).count == 50)
            let others = addresses.filter { !$0.hasPrefix("\(site)/almanac/") }
            #expect(others == ["\(site)/", "\(site)/privacy", "\(site)/health-data"])
            for address in addresses {
                let page = try await open(String(address.dropFirst(site.count)), in: client)
                #expect(page.headers[.init("Link")!] == "<\(address)>; rel=\"canonical\"")
                #expect(page.text.contains("<meta property=\"og:url\""))
            }
        }
    }

    /// Search engines leave out what asks for it. Opening the site doesn't change that, and an invite always asks.
    @Test
    func searchEnginesWaitUntilTheyAreLetIn() async throws {
        for (isOpen, isListed) in [(false, false), (true, false), (true, true)] {
            try await withSite(isOpen: isOpen, isListed: isListed) { client, config in
                let expected: String? = isListed ? nil : "noindex"
                for address in ["/", "/almanac/iron", "/settings", "/privacy", "/sitemap.xml"] {
                    let page = try await open(address, in: client)
                    #expect(page.headers[.init("X-Robots-Tag")!] == expected, "\(address)")
                }
                let code = try await newCode(["Ming"], config: config)
                let invite = try await open("/invite/\(code)", in: client)
                #expect(invite.headers[.init("X-Robots-Tag")!] == "noindex")
            }
        }
    }

    @Test(arguments: [
        ("/privacy", "Privacy policy", "What we keep"), ("/health-data", "Your health data", "What counts"),
    ])
    func thePrivacyPagesCanBeRead(address: String, title: String, part: String) async throws {
        try await withPages { client in
            let page = try await open(address, in: client)
            #expect(page.text.contains("<title>\(title) – Bowl &amp; Page</title>"))
            #expect(page.text.contains("<h1>\(title)</h1>"))
            #expect(page.text.contains("<h2>\(part)</h2>"))
        }
    }

    /// Tools that check links ask like this, and get no page with the answer.
    @Test
    func sayWhetherAPageIsThere() async throws {
        try await withPages { client in
            for address in ["/", "/almanac/iron", "/sitemap.xml", "/health"] {
                try await client.execute(uri: address, method: .head) { response in
                    #expect(response.status == .ok, "\(address)")
                    #expect(response.body.readableBytes == 0)
                }
            }
            try await client.execute(uri: "/gone.png", method: .head) { response in
                #expect(response.status == .notFound)
            }
        }
    }

    // MARK: Helpers

    private func withPages(_ test: @Sendable (any TestClientProtocol) async throws -> Void) async throws {
        let router = try buildRouter(
            handlers: .forTests(), siteAddress: "https://bowlandpage.test",
            pageFolder: repository.appending(path: "web").path())
        try await Application(router: router).test(.router) { try await test($0) }
    }

    private func open(
        _ address: String, in client: any TestClientProtocol
    ) async throws -> (text: String, headers: HTTPFields) {
        try await client.execute(uri: address, method: .get) { response in
            #expect(response.status == .ok, "\(address)")
            return (String(buffer: response.body), response.headers)
        }
    }

    /// The words as a reader sees them.
    private func readable(_ html: String) -> String {
        html.replacing(/<[^>]*>/, with: "")
            .replacing("&quot;", with: "\"").replacing("&lt;", with: "<").replacing("&gt;", with: ">")
            .replacing("&amp;", with: "&")
    }
}
