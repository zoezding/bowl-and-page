import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// What the first badge page promises, against the real `content/`.
@Suite
struct FirstBadgeTests {
    private let content: FirstBadgeContent

    init() throws {
        let folder = repository.appending(path: "content")
        content = try FirstBadgeContent(folder: folder, book: Book(folder: folder))
    }

    // MARK: Which badge

    @Test
    func threeBowlsOfBeefNoodleSoup() async throws {
        var found: [String] = []
        for _ in 1...3 {
            let bowl = try await reply(to: "Beef noodle soup", found: found)
            found.append(try #require(bowl.badge).id)
        }
        #expect(found == ["iron", "water", "the-route"])

        let fourth = try await reply(to: "Beef noodle soup", found: found)
        #expect(fourth.badge == nil)
        #expect(!fourth.foods.isEmpty)
    }

    /// The outline flies out of the word that brought the badge.
    @Test
    func saysWhichFoodBroughtIt() async throws {
        let toast = try await reply(to: "Toast with peanut butter").badge
        #expect(toast?.id == "fats")
        #expect(toast?.broughtBy == FoundFood(id: "peanut-butter", start: 11, length: 13))

        // Here the whole meal did.
        let chicken = try await reply(to: "Chicken and rice").badge
        #expect(chicken?.id == "the-route")
        #expect(chicken?.broughtBy == nil)
    }

    // MARK: Which foods

    @Test(arguments: [
        ("Beef noodle soup with an egg and bok choy", ["beef", "noodles", "broth", "egg", "bok-choy"]),
        ("Toast with peanut butter", ["bread", "peanut-butter"]),
        ("2 eggs, 1 tomato and some strawberry jam", ["egg", "tomato", "strawberries", "jam"]),
        ("Green curry on a date", []),
        ("Eggs, then more eggs", ["egg"]),
        ("asdfgh", []),
        ("", []),
    ] as [(String, [String])])
    func findsFoods(_ words: String, _ expected: [String]) {
        #expect(content.foods.foods(in: words).map(\.food) == expected)
    }

    /// The page paints these letters, so they have to be the right ones.
    @Test
    func countsLikeABrowser() {
        let words = "🍜 Beef noodle soup"
        let beef = content.foods.foods(in: words)[0]
        #expect(beef == FoodFinder.Match(food: "beef", start: 3, length: 4))
    }

    // MARK: The question

    @Test
    func theAnswerStaysOnTheServer() async throws {
        try await app().test(.router) { client in
            let body = ByteBuffer(string: #"{"words": "Beef noodle soup", "found": []}"#)
            try await client.execute(uri: "/api/entries", method: .post, body: body) { response in
                #expect(response.status == .ok)
                let text = String(buffer: response.body)
                #expect(text.contains("How oxygen gets a ride."))
                #expect(!text.contains("answer"))
                #expect(!text.contains("Lentils do bring iron"))
                #expect(!text.contains("red blood cells"))
            }
        }
    }

    @Test
    func aWrongAnswerBringsTheHint() throws {
        let reply = try #require(content.book.reply(to: NewAnswer(badge: "iron", choice: "lentils")))
        #expect(!reply.right)
        #expect(reply.hint?.hasPrefix("Lentils do bring iron.") == true)
        #expect(reply.lesson == nil)
    }

    @Test
    func refusesWhatItCannotAnswer() async throws {
        #expect(content.book.reply(to: NewAnswer(badge: "iron", choice: "soup")) == nil)
        #expect(content.book.reply(to: NewAnswer(badge: "insulin", choice: "beef")) == nil)

        try await app().test(.router) { client in
            let long = String(repeating: "a", count: 501)
            let body = ByteBuffer(string: #"{"words": "\#(long)", "found": []}"#)
            try await client.execute(uri: "/api/entries", method: .post, body: body) { response in
                #expect(response.status == .unprocessableContent)
                #expect(!String(buffer: response.body).contains("aaa"))
            }
        }
    }

    // MARK: Emergencies

    @Test
    func anEmergencyComesFirst() async throws {
        for words in content.emergency.shouldMatch {
            let answer = try await reply(to: words)
            #expect(answer.emergency == "Call 911 or your local emergency number now.", "\(words)")
            #expect(answer.badge == nil)
            #expect(answer.foods.isEmpty)
        }
        for words in content.emergency.shouldNotMatch {
            let answer = try await reply(to: words)
            #expect(answer.emergency == nil, "\(words)")
        }
    }

    private func reply(to words: String, found: [String] = []) async throws -> EntryReply {
        try await content.reply(to: NewEntry(words: words, found: found), trialBadge: askTheRules)
    }

    private func app() throws -> some ApplicationProtocol {
        Application(router: try buildRouter(handlers: .forTests(firstBadge: true)))
    }
}

/// The top folder of the repo, found from where this file is.
private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
