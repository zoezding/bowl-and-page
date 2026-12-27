import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// The chapter challenges and their stamps. Most of these need a real PostgreSQL.
@Suite
struct ChallengeTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")
    private let vancouver = TimeZone(identifier: "America/Vancouver")!
    /// In Vancouver it is still the evening of the 24th.
    private let evening = try! Date("2026-12-25T04:00:00Z", strategy: .iso8601)
    private let press = Challenge.Press(force: 0.8, angle: -0.1, across: 0.5, down: 0.6)
    private let one = ["challenge-1-1", "challenge-1-2", "challenge-1-3", "challenge-1-4", "challenge-1-5"]

    // MARK: The questions

    @Test
    func everyChapterHasFiveToAsk() throws {
        let book = try Book(folder: contentFolder)
        let questions = try ChallengeQuestions(folder: contentFolder, book: book)
        for chapter in book.chapters {
            let picked = try #require(questions.pick(for: chapter.number))
            #expect(picked.count == 5 && Set(picked).count == 5)
            // In the order of the book, so it gets harder and not easier.
            #expect(picked == picked.sorted())
            for id in picked {
                let question = try #require(questions[id])
                #expect(chapter.sections.contains(question.section))
                #expect(question.choices.contains(question.answer))
                #expect(question.choices.count == question.others.count + 1)
            }
        }
        #expect(questions.pick(for: 6) == nil && questions.pick(for: -1) == nil)
        // The bigger pools don't always bring the same five.
        #expect(Set((1...40).compactMap { _ in questions.pick(for: 1) }).count > 1)
    }

    @Test
    func aChoiceStandsWhereTheQuestionNamesIt() throws {
        let questions = try ChallengeQuestions(folder: contentFolder, book: Book(folder: contentFolder))
        #expect(questions["challenge-0-2"]?.choices == ["Rice", "Tofu", "Noodles", "Bread"])
        #expect(questions["challenge-1-7"]?.choices == ["Olive oil", "Butter"])
        // It doesn't name these.
        #expect(questions["challenge-0-1"]?.choices == ["Grain foods", "Protein foods", "Vegetables and fruits"])
    }

    // MARK: From the first question to the stamp

    @Test
    func fourRightEarnTheStamp() async throws {
        try await withGoogle { client, config, google in
            let questions = try ChallengeQuestions(folder: contentFolder, book: Book(folder: contentFolder))
            let phone = try await member(ming, google, client, config)
            #expect(try await theirs(phone, client) == [])

            var now = try await start(0, phone, client)
            #expect(now.chapter == 0 && now.right == [] && now.earnedWith == nil && now.stamp == nil)
            for (number, isRight) in [true, true, false, true, true].enumerated() {
                let asked = try #require(now.question)
                let question = try #require(questions[asked.id])
                #expect(asked == .init(question))
                #expect(try await stamp(0, phone, client).status == .notFound, "Not earned yet")
                if number == 2 {
                    // On another device it goes on at the same question.
                    var computer = Browser()
                    _ = try await computer.signIn(as: ming, at: google, in: client)
                    #expect(try await theirs(computer, client) == [now])
                }
                let choice = isRight ? question.answer : question.others[0]
                let reply = try await answer(asked.id, choice, in: 0, phone, client)
                #expect(reply.right == isRight && reply.answer == question.answer)
                #expect(reply.section == question.section)
                // Sent again, or with a better idea, it is still the first answer.
                let again = try await answer(asked.id, question.answer, in: 0, phone, client)
                #expect(again == reply)
                now = reply.challenge
            }
            #expect(now.question == nil && now.right == [true, true, false, true, true])
            #expect(now.earnedWith == now.right && now.stamp == nil)
            // They left, and it waits.
            #expect(try await theirs(phone, client) == [now])

            #expect(try await stamp(0, force: 1.2, phone, client).status == .badRequest)
            let pressed = try read(Sent.self, try await stamp(0, force: 0.3, phone, client))
            #expect(pressed.stamp?.force == 0.3 && pressed.stamp?.angle == -0.1)
            #expect(pressed.stamp?.across == 0.5 && pressed.stamp?.down == 0.6)
            // Too light, so once more.
            let second = try read(Sent.self, try await stamp(0, force: 0.9, phone, client))
            #expect(second.stamp?.force == 0.9)

            // Whatever comes out of the next one, the stamp stays.
            now = try await start(0, phone, client)
            #expect(now.right == [] && now.question != nil && now.stamp == second.stamp)
            while let asked = now.question {
                let question = try #require(questions[asked.id])
                now = try await answer(asked.id, question.others[0], in: 0, phone, client).challenge
            }
            #expect(now.right == Array(repeating: false, count: 5))
            #expect(now.stamp == second.stamp && now.earnedWith == second.earnedWith)
            // It coloured nothing in.
            #expect(try await phone.stickers(in: client) == Stickers())
        }
    }

    @Test
    func threeRightEarnNothing() {
        var challenge = Challenge(chapter: 1, questions: one)
        for (id, isRight) in zip(one, [true, false, true, false, true]) {
            #expect(challenge.next == id)
            #expect(challenge.answer(id, isRight: isRight) == isRight)
        }
        #expect(challenge.next == nil && challenge.earnedWith == nil)
    }

    @Test
    func onlyTheQuestionThatIsUpCanBeAnswered() {
        var challenge = Challenge(chapter: 1, questions: one)
        #expect(challenge.answer(one[1], isRight: true) == nil)
        #expect(challenge.answer("challenge-0-1", isRight: true) == nil)
        #expect(challenge.right == [])
    }

    // MARK: Whose it is

    @Test
    func nobodyElseSeesOrPressesIt() async throws {
        try await withGoogle { client, config, google in
            let a = try await member(ming, google, client, config)
            let b = try await member(lin, google, client, config)
            try await earn(0, a, client)
            let before = try await theirs(a, client)

            #expect(try await theirs(b, client) == [])
            #expect(try await stamp(0, b, client).status == .notFound)
            let asked = try await start(1, a, client).question
            let body = #"{"question": "\#(asked?.id ?? "")", "choice": "\#(asked?.choices[0] ?? "")"}"#
            #expect(try await b.ask(.post, "/api/challenges/1/answers", body: body, in: client).status == .notFound)
            #expect(try await theirs(a, client).first == before.first)
            #expect(try await theirs(a, client).last?.right == [])

            // Someone who only has a trial, or nothing, has none.
            var trial = Browser(invite: try await newCode(["Kai"], config: config))
            trial.session = try await trial.write("Toast", start: Start(), in: client).session
            for browser in [trial, Browser()] {
                #expect(try await browser.ask(.get, "/api/challenges", in: client).status == .notFound)
                #expect(try await browser.ask(.post, "/api/challenges/0", in: client).status == .notFound)
                #expect(try await stamp(0, browser, client).status == .notFound)
            }
            #expect(try await count("page_stamps", config: config) == 2)
        }
    }

    @Test
    func aWrongAddressOrChoiceChangesNothing() async throws {
        try await withGoogle { client, config, google in
            let browser = try await member(ming, google, client, config)
            #expect(try await browser.ask(.post, "/api/challenges/6", in: client).status == .notFound)
            let asked = try await start(0, browser, client).question
            let body = #"{"question": "\#(asked?.id ?? "")", "choice": "Pizza"}"#
            let reply = try await browser.ask(.post, "/api/challenges/0/answers", body: body, in: client)
            #expect(reply.status == .unprocessableContent && !reply.text.contains("Pizza"))
            #expect(try await theirs(browser, client).map(\.right) == [[]])
        }
    }

    // MARK: The database

    @Test
    func theStampHasTheirDay() async throws {
        try await withMember { diary, browser in
            _ = try await diary.startChallenge(of: 1, asking: one, in: browser, at: evening)
            for id in one {
                _ = try await diary.answerChallenge(of: 1, id, isRight: true, in: browser, at: evening)
            }
            func date(after hours: Double) async throws -> String? {
                let later = evening.addingTimeInterval(hours * 3600)
                return try await diary.stamp(1, pressing: press, in: browser, from: vancouver, at: later)?.stamp?.date
            }
            #expect(try await date(after: 0) == "2026-12-24")
            // It says when they pressed the one that is there.
            #expect(try await date(after: 24) == "2026-12-25")
        }
    }

    @Test
    func answeringTwiceAtOnceCountsOnce() async throws {
        try await withMember { diary, browser in
            _ = try await diary.startChallenge(of: 1, asking: one, in: browser, at: evening)
            let (first, now) = (one[0], evening)
            let answered = try await together(4) { number in
                try await diary.answerChallenge(of: 1, first, isRight: number == 1, in: browser, at: now)
            }
            let challenge = try await diary.challenges(in: browser, at: evening)?.first
            #expect(challenge?.right.count == 1)
            #expect(answered.allSatisfy { $0?.challenge == challenge && $0?.wasRight == challenge?.right.first })
        }
    }

    // MARK: Helpers

    private struct Sent: Decodable, Equatable {
        struct Asked: Decodable, Equatable {
            var id: String
            var text: String
            var choices: [String]
            var foods: [String]

            init(_ question: ChallengeQuestion) {
                id = question.id
                text = question.text
                choices = question.choices
                foods = question.foods ?? []
            }
        }
        struct Stamp: Decodable, Equatable {
            var force: Double
            var angle: Double
            var across: Double
            var down: Double
            var date: String
        }
        var chapter: Int
        var right: [Bool]
        var question: Asked?
        var earnedWith: [Bool]?
        var stamp: Stamp?
    }

    private struct Judged: Decodable, Equatable {
        var right: Bool
        var answer: String
        var section: String
        var challenge: Sent
    }

    private func read<Value: Decodable>(_ type: Value.Type, _ reply: Reply) throws -> Value {
        #expect(reply.status == .ok)
        return try JSONDecoder().decode(type, from: Data(reply.text.utf8))
    }

    private func theirs(_ browser: Browser, _ client: any TestClientProtocol) async throws -> [Sent] {
        try read([Sent].self, try await browser.ask(.get, "/api/challenges", in: client))
    }

    /// The answer to a question is never in it.
    private func start(
        _ chapter: Int, _ browser: Browser, _ client: any TestClientProtocol
    ) async throws -> Sent {
        let reply = try await browser.ask(.post, "/api/challenges/\(chapter)", in: client)
        #expect(!reply.text.contains("answer") && !reply.text.contains("section"))
        return try read(Sent.self, reply)
    }

    private func answer(
        _ question: String, _ choice: String, in chapter: Int, _ browser: Browser, _ client: any TestClientProtocol
    ) async throws -> Judged {
        let body = #"{"question": "\#(question)", "choice": "\#(choice)"}"#
        let reply = try await browser.ask(.post, "/api/challenges/\(chapter)/answers", body: body, in: client)
        return try read(Judged.self, reply)
    }

    private func stamp(
        _ chapter: Int, force: Double = 0.8, _ browser: Browser, _ client: any TestClientProtocol
    ) async throws -> Reply {
        let body = """
            {"force": \(force), "angle": -0.1, "across": 0.5, "down": 0.6, "timeZone": "America/Toronto"}
            """
        return try await browser.ask(.patch, "/api/challenges/\(chapter)", body: body, in: client)
    }

    /// All five right.
    private func earn(_ chapter: Int, _ browser: Browser, _ client: any TestClientProtocol) async throws {
        let questions = try ChallengeQuestions(folder: contentFolder, book: Book(folder: contentFolder))
        var next = try await start(chapter, browser, client).question
        while let asked = next {
            let right = try #require(questions[asked.id]).answer
            next = try await answer(asked.id, right, in: chapter, browser, client).challenge.question
        }
    }

    /// Someone who signed in and hasn't written anything yet.
    private func member(
        _ account: GoogleAccount, _ google: StandInGoogle, _ client: any TestClientProtocol, _ config: ConfigReader
    ) async throws -> Browser {
        var browser = Browser(invite: try await newCode([account.id], config: config))
        _ = try await browser.signIn(as: account, at: google, in: client)
        return browser
    }

    private func withMember(_ test: (DatabaseDiary, SessionToken) async throws -> Void) async throws {
        try await withDiary { diary, code in
            let signedIn = try await diary.signIn(ming, in: nil, with: code, at: evening)
            guard case .signedIn(let browser, _) = signedIn else { throw NotSignedIn() }
            try await test(diary, browser)
        }
    }

    private struct NotSignedIn: Error {}
}
