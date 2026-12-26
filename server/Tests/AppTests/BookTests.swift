import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// What the Food Almanac promises, against the real `content/`.
@Suite
struct BookTests {
    private let book: Book

    init() throws {
        book = try Book(folder: repository.appending(path: "content"))
    }

    // MARK: Chapters

    @Test
    func theFirstChapterHasItsSevenSections() async throws {
        try await withBook { client in
            try await client.execute(uri: "/api/chapters/0", method: .get) { response in
                #expect(response.status == .ok)
                let chapter = try JSONDecoder().decode(Contents.self, from: Data(buffer: response.body))
                #expect(chapter.name == "What’s on the plate")
                #expect(chapter.sections.map(\.id) == firstChapter)
                #expect(chapter.sections[1].name == "Grain foods")
            }
        }
    }

    /// The other 40 lessons are written, but their pages aren't ready.
    @Test(arguments: [
        "/api/chapters/1", "/api/chapters/9", "/api/chapters/one",
        "/api/sections/iron", "/api/sections/nothing",
        "/almanac/iron", "/almanac/nothing",
    ])
    func whatIsNotOpenAnswersNotFound(_ address: String) async throws {
        try await withBook { client in
            try await client.execute(uri: address, method: .get) { response in
                #expect(response.status == .notFound)
            }
        }
    }

    // MARK: Questions

    /// The browser gets the choices, and nothing about which of them is right.
    @Test(arguments: firstChapter)
    func theAnswerStaysOnTheServer(_ id: String) async throws {
        let section = try #require(book.openSection(id))
        let hint = try #require(section.lesson.question.example.hint)

        try await withBook { client in
            try await client.execute(uri: "/api/sections/\(id)", method: .get) { response in
                #expect(response.status == .ok)
                let json = try JSONSerialization.jsonObject(with: Data(buffer: response.body))
                let fields = try #require(json as? [String: Any])
                let expected: Set = [
                    "id", "chapter", "name", "summary", "text", "mats", "question", "choices", "sources",
                ]
                #expect(Set(fields.keys) == expected)
                #expect(!String(buffer: response.body).contains(hint))

                let choices = try #require(fields["choices"] as? [[String: String]])
                #expect(choices.allSatisfy { Set($0.keys).isSubset(of: ["word", "picture"]) })
                let words = choices.compactMap { $0["word"] }
                #expect(words == words.sorted { $0.lowercased() < $1.lowercased() })
            }
        }
    }

    @Test(arguments: firstChapter)
    func everyQuestionHasOneRightAnswer(_ id: String) throws {
        let choices = try #require(book.openSection(id)).choices
        #expect(choices.count == 3)

        var right = 0
        for choice in choices {
            let reply = try #require(book.reply(to: NewAnswer(badge: id, choice: choice)))
            right += reply.right ? 1 : 0
            // A wrong answer brings the hint, and nothing else.
            #expect((reply.hint != nil) != reply.right)
            #expect((reply.lesson != nil) == reply.right)
        }
        #expect(right == 1)
    }

    @Test
    func answersOnlyWhatIsOpen() async throws {
        try await withBook { client in
            let right = try await answer("tortilla", to: "grain-foods", with: client)
            let unknown = try await answer("rice", to: "grain-foods", with: client)
            let closed = try await answer("beef", to: "iron", with: client)
            #expect(right == .ok)
            #expect(unknown == .unprocessableContent)
            #expect(closed == .notFound)
        }
        // The first badge asks about chapters that aren't open yet.
        try await withBook(alsoAnswers: ["iron"]) { client in
            let status = try await answer("beef", to: "iron", with: client)
            #expect(status == .ok)
        }
    }

    // MARK: Pages

    @Test(arguments: ["/almanac", "/almanac/grain-foods"])
    func everyPageOfTheBookIsTheSameFile(_ address: String) async throws {
        try await withBook { client in
            try await client.execute(uri: address, method: .get) { response in
                #expect(response.status == .ok)
                #expect(String(buffer: response.body) == "<h1>Bowl & Page</h1>")
                #expect(response.headers[.contentType]?.hasPrefix("text/html") == true)
                #expect(response.headers[.contentSecurityPolicy]?.contains("default-src 'self'") == true)
                #expect(response.headers[.cacheControl] == "no-cache")
            }
        }
    }

    // MARK: Helpers

    private struct Contents: Decodable {
        var name: String
        var sections: [Entry]

        struct Entry: Decodable {
            var id: String
            var name: String
        }
    }

    /// The routes of the book, with the smallest page there can be.
    private func withBook(
        alsoAnswers: Set<String> = [],
        _ test: @Sendable (any TestClientProtocol) async throws -> Void
    ) async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "book-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("<h1>Bowl & Page</h1>".utf8).write(to: folder.appending(path: "index.html"))

        let router = buildRouter(pageFolder: folder.path()) { true }
        addBookRoutes(to: router, book: book, alsoAnswers: alsoAnswers)
        addBookPages(to: router, book: book, pageFolder: folder.path())
        try await Application(router: router).test(.router) { client in
            try await test(client)
        }
    }
}

/// Sends an answer, and gives back the status.
private func answer(
    _ choice: String,
    to badge: String,
    with client: any TestClientProtocol
) async throws -> HTTPResponse.Status {
    let body = ByteBuffer(string: #"{"badge": "\#(badge)", "choice": "\#(choice)"}"#)
    return try await client.execute(uri: "/api/answers", method: .post, body: body) { $0.status }
}

/// In the order of the book.
private let firstChapter = [
    "vegetables-and-fruits", "grain-foods", "protein-foods", "oils-sauces-and-spreads",
    "drinks-count", "taking-a-dish-apart", "the-plate-picture",
]

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
