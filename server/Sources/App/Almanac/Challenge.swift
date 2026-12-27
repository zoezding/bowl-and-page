import Foundation

/// What someone did with the challenge of one chapter: a row of `page_stamps`.
struct Challenge: Equatable, Sendable {
    /// Five questions, and the stamp takes four right ones.
    static let length = 5
    static let enough = 4

    /// Counted from 0.
    var chapter: Int
    /// The ids of the ones it asks.
    var questions: [String]
    /// For each one they answered, whether that was right.
    var right: [Bool] = []
    /// The answers that earned the stamp, the latest time that enough of them were right. A challenge that
    /// goes worse later doesn't change them.
    var earnedWith: [Bool]?
    /// Nil until they press it.
    var stamp: Stamp?

    /// The four numbers that always draw the same stamp.
    struct Press: Equatable, Sendable {
        /// From 0, a light touch, to 1.
        var force: Double
        /// In radians.
        var angle: Double
        /// Where its middle is, from 0 to 1.
        var across: Double
        var down: Double

        /// Nobody can press it any other way.
        var isPossible: Bool {
            [force, across, down].allSatisfy { (0...1).contains($0) } && (-1...1).contains(angle)
        }
    }

    struct Stamp: Equatable, Sendable {
        var press: Press
        /// The day they pressed it, such as "2026-12-24".
        var date: String
    }

    /// The id of the question that is up. Nil once it's over.
    var next: String? {
        questions.dropFirst(right.count).first
    }

    /// Whether their answer to this question was right. Only the first one counts, so one that arrives twice
    /// changes nothing. Nil when this question isn't up yet, or not in this challenge.
    mutating func answer(_ question: String, isRight: Bool) -> Bool? {
        guard let place = questions.firstIndex(of: question), place <= right.count else { return nil }
        if place == right.count {
            right.append(isRight)
            if next == nil, right.count(where: \.self) >= Self.enough { earnedWith = right }
        }
        return right[place]
    }
}

/// After an answer.
struct AnsweredChallenge: Equatable, Sendable {
    var challenge: Challenge
    /// Of the first answer to this question.
    var wasRight: Bool
}

/// The questions of the challenges, from `content/questions.json`. They are the same for everyone, and
/// don't depend on what someone ate.
struct ChallengeQuestions: Sendable {
    /// In the order of the book.
    private var pools: [Int: [ChallengeQuestion]] = [:]

    /// - Parameter folder: the repo's `content/`.
    init(folder: URL, book: Book) throws {
        for question in try readContent("questions.json", in: folder, as: File.self).challenge {
            guard let section = book.section(question.section) else {
                throw MissingSection(question: question.id)
            }
            pools[section.chapter, default: []].append(question)
        }
    }

    /// The ids for a new challenge, in the order of the book. Nil when there is no such chapter.
    func pick(for chapter: Int) -> [String]? {
        guard let pool = pools[chapter]?.map(\.id) else { return nil }
        let picked = pool.shuffled().prefix(Challenge.length)
        return pool.filter(picked.contains)
    }

    subscript(id: String) -> ChallengeQuestion? {
        pools.values.joined().first { $0.id == id }
    }

    struct MissingSection: Error {
        var question: String
    }

    private struct File: Decodable {
        var challenge: [ChallengeQuestion]
    }
}

struct ChallengeQuestion: Decodable, Sendable {
    /// Stays the same for good, because we save it: `challenge-0-2`.
    var id: String
    /// The one that explains it.
    var section: String
    var text: String
    var answer: String
    var others: [String]
    /// The drawings that stand up for it.
    var foods: [String]?

    /// In the order the question names them. When it doesn't name all of them, they are in alphabetical
    /// order. Either way, the place of a choice gives nothing away.
    var choices: [String] {
        let all = ([answer] + others).sorted { $0.lowercased() < $1.lowercased() }
        let named = all.compactMap { choice in
            text.range(of: choice, options: .caseInsensitive).map { (choice: choice, start: $0.lowerBound) }
        }
        return named.count == all.count ? named.sorted { $0.start < $1.start }.map(\.choice) : all
    }
}
