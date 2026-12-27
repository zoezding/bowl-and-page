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
    func threeBowlsOfBeefNoodleSoup() throws {
        var found: [String] = []
        for _ in 1...3 {
            let reply = content.reply(to: NewEntry(words: "Beef noodle soup", found: found))
            found.append(try #require(reply.badge).id)
        }
        #expect(found == ["iron", "water", "the-route"])

        let fourth = content.reply(to: NewEntry(words: "Beef noodle soup", found: found))
        #expect(fourth.badge == nil)
        #expect(!fourth.foods.isEmpty)
    }

    /// The same cases that test the Rego rule. The ones with a feeling, a claim or a
    /// food we don't recognise are left out, because this page doesn't read those.
    @Test
    func picksTheSameBadgeAsRego() throws {
        struct File: Decodable {
            var trial_cases: [Case]
        }
        struct Case: Decodable {
            var name: String
            var input: Input
            var badge: String?
        }
        struct Input: Decodable {
            var foods: [String?]
            var feelings: [String]
            var has_claim: Bool
            var found: [String]
        }
        let data = try Data(contentsOf: repository.appending(path: "policy/testdata/trial.json"))
        let cases = try JSONDecoder().decode(File.self, from: data).trial_cases.filter {
            $0.input.feelings.isEmpty && !$0.input.has_claim && !$0.input.foods.contains(nil)
        }
        #expect(cases.count >= 10)
        for one in cases {
            let pick = TrialBadge.pick(foods: one.input.foods.compactMap(\.self), found: one.input.found)
            #expect(pick?.badge == one.badge, "\(one.name)")
        }
    }

    @Test
    func everyFoodInTheOrderExists() throws {
        let data = try Data(contentsOf: repository.appending(path: "content/foods.json"))
        let known = Set(try JSONDecoder().decode([Food].self, from: data).map(\.id))
        for row in TrialBadge.order {
            #expect(row.foods.isSubset(of: known), "\(row.badge)")
            #expect(content.book.section(row.badge) != nil, "\(row.badge)")
        }
    }

    // MARK: Which foods

    @Test(arguments: [
        ("Beef noodle soup with an egg and bok choy", ["beef", "noodles", "broth", "egg", "bok-choy"]),
        ("Toast with peanut butter", ["bread", "peanut-butter"]),
        ("2 eggs, 1 tomato and some strawberry jam", ["egg", "tomato", "strawberries", "jam"]),
        ("Green curry on a date", []),
        ("Fruit salad and a fruit yogurt", ["fruit", "flavoured-yogurt"]),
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
    func everyBadgeCanBeColouredIn() throws {
        #expect(TrialBadge.all.count == 6)
        for id in TrialBadge.all {
            let badge = try #require(content.book.section(id))
            #expect(badge.choices.count >= 2)
            let right = try badge.choices.filter {
                try #require(content.book.reply(to: NewAnswer(badge: id, choice: $0))).right
            }
            #expect(right.count == 1, "\(id)")
        }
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
    func anEmergencyComesFirst() {
        for words in content.emergency.shouldMatch {
            let reply = content.reply(to: NewEntry(words: words, found: []))
            #expect(reply.emergency == "Call 911 or your local emergency number now.", "\(words)")
            #expect(reply.badge == nil)
            #expect(reply.foods.isEmpty)
        }
        for words in content.emergency.shouldNotMatch {
            #expect(content.reply(to: NewEntry(words: words, found: [])).emergency == nil, "\(words)")
        }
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
