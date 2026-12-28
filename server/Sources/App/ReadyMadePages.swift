import Foundation
import Hummingbird

/// The pages whose words are in their HTML already, for whoever doesn't run the code of a page: search engines, chat
/// apps that show a link, and a browser without JavaScript. With JavaScript, the page takes the place of these words
/// before anyone sees them.
struct ReadyMadePages: Sendable {
    /// First the home page, then every section of the book, then the two privacy pages. `sitemap.xml` lists exactly
    /// these, so nothing that belongs to a person can be in here.
    let all: [ReadyMadePage]
    var home: ReadyMadePage { all[0] }

    /// - Parameters:
    ///   - folder: the repo's `content/`.
    ///   - isOpen: whether everyone gets in, and not only friends.
    init(folder: URL, book: Book, isOpen: Bool = false) throws {
        let sections = book.chapters.flatMap { chapter in
            chapter.sections.compactMap { id in
                book.section(id).map { ReadyMadePage(id, $0, in: chapter, of: book) }
            }
        }
        func privacyPage(_ title: String, at address: String, in file: String) throws -> ReadyMadePage {
            let words = try String(contentsOf: folder.appending(path: "pages/\(file).html"), encoding: .utf8)
            return ReadyMadePage(
                address: address, preview: Preview(tab: title, title: title),
                words: "\(wayHome)\n<h1>\(title)</h1>\n\(words)")
        }
        all =
            [ReadyMadePage(homeWith: book, isOpen: isOpen)] + sections + [
                try privacyPage("Privacy policy", at: "/privacy", in: "privacy-policy"),
                try privacyPage("Your health data", at: "/health-data", in: "health-data"),
            ]
    }

    /// An address without words of its own has those of the home page.
    func page(at path: String) -> ReadyMadePage {
        let address = "/" + path.split(separator: "/").joined(separator: "/")
        return all.first { $0.address == address } ?? home
    }

    /// Tells search engines which pages there are.
    func sitemap(siteAddress: String) -> String {
        let pages = all.compactMap(\.address).map { "  <url><loc>\(siteAddress)\($0)</loc></url>" }
        return """
            <?xml version="1.0" encoding="UTF-8"?>
            <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
            \(pages.joined(separator: "\n"))
            </urlset>

            """
    }
}

struct ReadyMadePage: Sendable {
    /// Such as "/almanac/iron". An invite has none: with the one of the home page, some apps would show that page's
    /// preview.
    var address: String?
    /// Without one, it stays the one in `web/index.html`, which is for the home page.
    var preview: Preview?
    /// HTML, in which everything from `content/` is escaped.
    var words: String

    /// The page that Vite built, with all of this in it.
    func html(from pageFolder: String, siteAddress: String) throws -> String {
        guard var page = try? String(contentsOfFile: "\(pageFolder)/index.html", encoding: .utf8) else {
            throw HTTPError(.notFound)
        }
        if let preview {
            write(preview.html(at: address, siteAddress: siteAddress), between: "preview", in: &page)
        }
        write("<main class=\"ready-made\">\n\(words)\n</main>", between: "words", in: &page)
        return page
    }

    /// Writes between two comments of `web/index.html`, such as `<!-- words -->` and `<!-- /words -->`. A page
    /// without them stays as it is.
    private func write(_ html: String, between mark: String, in page: inout String) {
        guard let start = page.range(of: "<!-- \(mark) -->"),
            let end = page.range(of: "<!-- /\(mark) -->", range: start.upperBound..<page.endIndex)
        else {
            return
        }
        page.replaceSubrange(start.upperBound..<end.lowerBound, with: "\n\(html)\n")
    }
}

/// What a chat app shows of a link, and what the browser's tab says.
struct Preview: Sendable {
    /// Nil for an invite, whose tab only has our name.
    var tab: String?
    var title: String
    var line = "Every bowl has a page"
    var picture = "/preview.jpg"
    var width = 1200
    var height = 630

    fileprivate func html(at address: String?, siteAddress: String) -> String {
        let tab = tab.map { "\(escaped($0)) – Bowl &amp; Page" } ?? "Bowl &amp; Page"
        let ownAddress = address.map { "\n<meta property=\"og:url\" content=\"\(siteAddress)\($0)\" />" } ?? ""
        return """
            <title>\(tab)</title>
            <meta name="description" content="\(escaped(line))" />
            <meta property="og:type" content="website" />
            <meta property="og:site_name" content="Bowl &amp; Page" />
            <meta property="og:title" content="\(escaped(title))" />
            <meta property="og:description" content="\(escaped(line))" />\(ownAddress)
            <meta property="og:image" content="\(siteAddress)\(picture)" />
            <meta property="og:image:width" content="\(width)" />
            <meta property="og:image:height" content="\(height)" />
            <meta name="twitter:card" content="\(width > height ? "summary_large_image" : "summary")" />
            """
    }
}

// MARK: - The words

private let wayHome = "<p><a href=\"/\">Bowl &amp; Page</a></p>"
private let notAdvice = "General knowledge, not medical advice. A dietitian hasn’t reviewed it yet."
private let privacyLinks =
    "<p><a href=\"/privacy\">Privacy policy</a> · <a href=\"/health-data\">Your health data</a></p>"

extension ReadyMadePage {
    fileprivate init(homeWith book: Book, isOpen: Bool) {
        let chapters = book.chapters.map { chapter in
            let sections = chapter.sections.compactMap { id in
                book.section(id).map { "<li>\(link(to: id, $0)): \(escaped($0.lesson.summary))</li>" }
            }
            return "<h3>\(escaped(chapter.name))</h3>\n<ul>\n\(sections.joined(separator: "\n"))\n</ul>"
        }
        self.init(
            address: "/",
            words: """
                <p>Bowl &amp; Page</p>
                <h1>Every bowl has a page</h1>
                <p>A food diary that explains what’s on your plate.</p>
                <p>The diary needs JavaScript. You can read the Food Almanac without it.</p>
                <h2>Food Almanac</h2>
                \(chapters.joined(separator: "\n"))
                <p>\(isOpen ? "" : "We’re testing with a few friends right now. ")\(notAdvice)</p>
                \(privacyLinks)
                """
        )
    }

    /// The lesson as it stands in the book, with its badge in pencil. The question isn't here, so neither is its
    /// answer.
    fileprivate init(_ id: String, _ section: BookSection, in chapter: BookChapter, of book: Book) {
        let lesson = section.lesson
        let picture = "/badges/outline/\(id).png"
        let others = chapter.sections.filter { $0 != id }.compactMap { other in
            book.section(other).map { "<li>\(link(to: other, $0))</li>" }
        }
        self.init(
            address: "/almanac/\(id)",
            // `web/badge-pictures.js` makes these pictures.
            preview: Preview(
                tab: section.name, title: section.name, line: lesson.summary, picture: picture, width: 512, height: 512
            ),
            words: """
                \(wayHome)
                <h1>\(escaped(section.name))</h1>
                <p>\(escaped(lesson.summary))</p>
                <img src="\(picture)" alt="" width="160" height="160" loading="lazy" />
                <p>\(textWithLinks(lesson))</p>
                \(explanations(in: lesson))\(card(in: lesson))<p>Sources: \(links(to: lesson.sources))</p>
                <p>The question on this page needs JavaScript.</p>
                <h2>\(escaped(chapter.name))</h2>
                <ul>
                \(others.joined(separator: "\n"))
                </ul>
                <p>\(notAdvice)</p>
                \(privacyLinks)
                """
        )
    }
}

/// A word that leads to one other page is a link, as in the book.
private func textWithLinks(_ lesson: Lesson) -> String {
    let text = lesson.example.joined(separator: " ")
    let words = (lesson.words ?? []).compactMap { word -> (place: Range<String.Index>, address: String)? in
        let section = word.leadsTo?.count == 1 ? word.leadsTo?.first : nil
        guard let address = section.map({ "/almanac/\($0)" }) ?? word.page, let place = text.range(of: word.word)
        else {
            return nil
        }
        return (place, address)
    }
    var html = ""
    var end = text.startIndex
    for word in words.sorted(by: { $0.place.lowerBound < $1.place.lowerBound }) where word.place.lowerBound >= end {
        html += escaped(text[end..<word.place.lowerBound])
        html += "<a href=\"\(escaped(word.address))\">\(escaped(text[word.place]))</a>"
        end = word.place.upperBound
    }
    return html + escaped(text[end...])
}

/// What the other words open in the book.
private func explanations(in lesson: Lesson) -> String {
    let all = (lesson.words ?? []).flatMap { word in
        word.says.map { [(word.word, $0)] } ?? (word.table ?? []).map { ($0.words, "\($0.means).") }
    }
    guard !all.isEmpty else { return "" }
    let lines = all.map { "<dt>\(escaped($0.0))</dt>\n<dd>\(escaped($0.1))</dd>\n" }
    return "<dl>\n\(lines.joined())</dl>\n"
}

/// The extra text of *Kinds of studies*.
private func card(in lesson: Lesson) -> String {
    guard let card = lesson.card else { return "" }
    return """
        <h2>\(escaped(card.title))</h2>
        <p>\(escaped(card.text.joined(separator: " ")))</p>
        <p>Sources: \(links(to: card.sources))</p>

        """
}

private func link(to id: String, _ section: BookSection) -> String {
    "<a href=\"/almanac/\(id)\">\(escaped(section.name))</a>"
}

private func links(to sources: [Lesson.Source]) -> String {
    sources.map { "<a href=\"\(escaped($0.url))\">\(escaped($0.name))</a>" }.joined(separator: " · ")
}

/// So that no word can become part of the page's code.
private func escaped(_ text: some StringProtocol) -> String {
    String(text)
        .replacing("&", with: "&amp;")
        .replacing("<", with: "&lt;")
        .replacing(">", with: "&gt;")
        .replacing("\"", with: "&quot;")
}
