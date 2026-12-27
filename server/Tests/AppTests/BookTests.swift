import API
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
    func theBookHasSixChaptersAnd47Sections() async throws {
        try await withBook { client in
            try await client.execute(uri: "/api/chapters", method: .get) { response in
                #expect(response.status == .ok)
                let chapters = try JSONDecoder().decode([Contents].self, from: Data(buffer: response.body))
                #expect(chapters.map(\.number) == [0, 1, 2, 3, 4, 5])
                #expect(chapters.map(\.sections.count) == [7, 8, 8, 8, 8, 8])
                #expect(chapters[0].name == "What’s on the plate")
                #expect(chapters[0].sections[1].name == "Grain foods")
                #expect(chapters.flatMap(\.sections).map(\.id) == everySection)
            }
        }
    }

    @Test(arguments: [
        "/api/sections/nothing", "/almanac/nothing",
        "/almanac/chapters/0", "/almanac/chapters/7", "/almanac/chapters/one", "/almanac/foods/nothing",
    ])
    func whatIsNotThereAnswersNotFound(_ address: String) async throws {
        try await withBook { client in
            try await client.execute(uri: address, method: .get) { response in
                #expect(response.status == .notFound)
            }
        }
    }

    // MARK: Foods, A to Z

    @Test
    func theBackHas36Foods() async throws {
        try await withBook { client in
            try await client.execute(uri: "/api/foods", method: .get) { response in
                let foods = try JSONDecoder().decode([BookFood].self, from: Data(buffer: response.body))
                #expect(foods.count == 36)
                #expect(foods.map(\.name) == foods.map(\.name).sorted())
                #expect(foods.first?.id == "bananas")
                #expect(foods.first { $0.id == "tortillas" }?.sections == ["grain-foods"])
                for food in foods {
                    let picture = repository.appending(path: "web/src/pictures/\(food.id).webp")
                    #expect(FileManager.default.fileExists(atPath: picture.path(percentEncoded: false)), "\(food.id)")
                }
            }
        }
    }

    // MARK: Questions

    /// The browser gets the choices, and nothing about which of them is right.
    @Test(arguments: everySection)
    func theAnswerStaysOnTheServer(_ id: String) async throws {
        let section = try #require(book.section(id))
        let hint = try #require(section.lesson.question.example.hint)

        try await withBook { client in
            try await client.execute(uri: "/api/sections/\(id)", method: .get) { response in
                #expect(response.status == .ok)
                let json = try JSONSerialization.jsonObject(with: Data(buffer: response.body))
                let fields = try #require(json as? [String: Any])
                let allowed: Set = [
                    "id", "chapter", "name", "summary", "text", "mats", "crowd", "tryIt", "rubOff",
                    "words",
                    "question", "choices", "card", "sources",
                ]
                #expect(Set(fields.keys).isSubset(of: allowed))
                #expect(!String(buffer: response.body).contains(hint))

                let choices = try #require(fields["choices"] as? [[String: String]])
                #expect(choices.allSatisfy { Set($0.keys).isSubset(of: ["word", "picture"]) })
                let words = choices.compactMap { $0["word"] }
                #expect(words == words.sorted { $0.lowercased() < $1.lowercased() })
            }
        }
    }

    @Test(arguments: everySection)
    func everyQuestionHasOneRightAnswer(_ id: String) throws {
        let choices = try #require(book.section(id)).choices
        #expect(choices.count >= 2)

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
    func refusesWhatItCannotAnswer() async throws {
        try await withBook { client in
            let right = try await answer("tortilla", to: "grain-foods", with: client)
            let noSuchChoice = try await answer("rice", to: "grain-foods", with: client)
            let noSuchBadge = try await answer("rice", to: "nothing", with: client)
            #expect(right == .ok)
            #expect(noSuchChoice == .unprocessableContent)
            #expect(noSuchBadge == .notFound)
        }
    }

    // MARK: Words

    /// A word that can be tapped is in the text, and leads to a section that exists.
    @Test(arguments: everySection)
    func everyWordOpensSomething(_ id: String) throws {
        let lesson = try #require(book.section(id)).lesson
        for word in (lesson.words ?? []).filter(\.opensSomething) {
            #expect(lesson.example.contains { $0.contains(word.word) }, "\(word.word)")
            for section in (word.leadsTo ?? []) + (word.table ?? []).map(\.section) {
                #expect(book.section(section) != nil, "\(section)")
            }
        }
        if let rubOff = lesson.rubOff {
            #expect(lesson.example.indices.contains(rubOff))
        }
    }

    // MARK: Pictures to play with

    @Test
    func everyFoodInTheBowlHasAMatAndAPicture() throws {
        let bowl = try #require(book.chapters[0].bowl)
        #expect(Set(bowl.foods.map(\.mat)) == Set(bowl.mats.indices))
        #expect(bowl.foods.count <= 7)
        for food in bowl.foods {
            let picture = repository.appending(path: "web/src/pictures/\(food.picture).webp")
            #expect(FileManager.default.fileExists(atPath: picture.path(percentEncoded: false)), "\(food.word)")
            // The hint names the mat, in lower case.
            #expect(food.hint.contains(bowl.mats[food.mat].lowercased()), "\(food.word)")
        }
    }

    /// What a figure points at has to be there: its foods, their drawings and the section that tells more.
    @Test
    func everyFigureFindsWhatItNames() throws {
        for figure in book.chapters.compactMap(\.figure) {
            let words = Set(figure.foods.map(\.word))
            for food in figure.foods {
                let picture = repository.appending(path: "web/src/pictures/\(food.picture).webp")
                #expect(FileManager.default.fileExists(atPath: picture.path(percentEncoded: false)), "\(food.word)")
            }
            for ask in figure.asks {
                #expect(!ask.says.isEmpty, "\(ask.name)")
                let named = (ask.strong ?? []) + (ask.light ?? []) + (ask.taken ?? [])
                #expect(words.isSuperset(of: named), "\(ask.name)")
                if let brings = ask.brings {
                    // The glass lies over the food it is named after.
                    #expect(words.contains(ask.name) && (1...3).contains(brings.count), "\(ask.name)")
                }
                if let shows = ask.shows {
                    let written = (figure.package?.words ?? []) + [figure.headline?.text].compactMap { $0 }
                    let places = written.filter { $0.contains(shows) }
                    #expect(places.count == 1, "\(ask.name)")
                }
                if let at = ask.at {
                    #expect(at.count == figure.foods.count, "\(ask.name)")
                    #expect(at.allSatisfy { (figure.places ?? []).indices.contains($0) }, "\(ask.name)")
                }
                if let section = ask.leadsTo {
                    #expect(book.section(section) != nil, "\(section)")
                }
            }
        }
    }

    /// Whoever changes an amount on the made-up package has to change its percentage too.
    @Test
    func thePercentagesOfThePackageAreRight() throws {
        let package = try #require(book.chapters.compactMap(\.figure?.package).first)
        // Canada's Daily Values, in grams and for sodium in milligrams.
        let dailyValues = ["Fibre": 28.0, "Sugars": 100, "Sodium": 2300]
        for row in package.table {
            let amount = try #require(row.amount.split(separator: " ").first.flatMap { Double($0) })
            let dailyValue = try #require(dailyValues[row.name])
            #expect(row.percent == "\(Int((amount / dailyValue * 100).rounded()))%", "\(row.name)")
        }
    }

    /// The handlers copy it field by field, so a forgotten one would go missing without an error.
    @Test
    func theApiSendsTheWholePicture() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        for chapter in book.chapters {
            let sent = Components.Schemas.Chapter(chapter, in: book)
            let sentFigure = try encoder.encode(sent.figure)
            let ownFigure = try encoder.encode(chapter.figure)
            #expect(sentFigure == ownFigure, "\(chapter.name)")
            let sentBowl = try encoder.encode(sent.bowl)
            let ownBowl = try encoder.encode(chapter.bowl)
            #expect(sentBowl == ownBowl, "\(chapter.name)")
        }
    }

    // MARK: Badges that act

    /// Each scene asks for its words by their number, so it has to find as many as it asks for.
    @Test(arguments: everySection)
    func everySceneFindsItsWords(_ id: String) throws {
        let file = repository.appending(path: "web/src/acts/scenes/\(id).js")
        let scene = try String(contentsOf: file, encoding: .utf8)
        let animation = try #require(book.section(id)).lesson.animation
        for (name, count) in [("spoken", animation.lines.count), ("written", animation.drawn?.count ?? 0)] {
            let numbers = try Regex<(Substring, Substring)>("\(name)\\[(\\d+)\\]")
            let asked = scene.matches(of: numbers).compactMap { Int($0.output.1) }
            #expect((asked.max() ?? -1) < count, "\(name)")
        }
    }

    // MARK: Pages

    @Test(arguments: [
        "/almanac", "/almanac/cover", "/almanac/chapters/6", "/almanac/iron",
        "/almanac/foods", "/almanac/foods/ice-cream",
    ])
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
        var number: Int
        var name: String
        var sections: [Entry]

        struct Entry: Decodable {
            var id: String
            var name: String
        }
    }

    /// The routes of the book, with the smallest page there can be.
    private func withBook(_ test: @Sendable (any TestClientProtocol) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "book-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("<h1>Bowl & Page</h1>".utf8).write(to: folder.appending(path: "index.html"))

        let router = try buildRouter(handlers: .forTests(), pageFolder: folder.path())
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

/// The 47 knowledge badges, in the order of the book.
private let everySection: [String] = {
    struct Badge: Decodable {
        var id: String
        var kind: String
    }
    let badges = try? readContent(
        "badges/badges.json",
        in: repository.appending(path: "content"),
        as: [Badge].self
    )
    return (badges ?? []).filter { $0.kind == "knowledge" }.map(\.id)
}()

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
