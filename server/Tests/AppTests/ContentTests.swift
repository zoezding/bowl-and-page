import Foundation
import Testing

/// Reads the lessons, chapters and questions in `content/`, and checks the
/// rules in `content/README.md`.
@Suite
struct ContentTests {
    @Test
    func everyKnowledgeBadgeHasALesson() throws {
        let expected = try Badge.knowledge().map { "\($0.page ?? -1)/\($0.id)" }
        let found = try LessonFile.all().map { "\($0.folder.prefix(1))/\($0.name)" }
        #expect(found.sorted() == expected.sorted())
    }

    @Test(arguments: try LessonFile.all())
    func lessonFollowsTheRules(_ file: LessonFile) {
        let lesson = file.lesson
        #expect(lesson.id == file.name)
        #expect(wordCount(lesson.summary) <= 10)
        #expect(!lesson.sources.isEmpty)
        let sources = lesson.sources + (lesson.card?.sources ?? [])
        #expect(sources.allSatisfy { $0.url.hasPrefix("https://") })
        let hasDate = lesson.checked.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil
        #expect(hasDate)

        // `own` is for later, but it stays checked. A few lessons have none.
        let example = lesson.example.joined(separator: " ")
        let ownText = lesson.own?.text.joined(separator: " ") ?? example
        let own = filled(ownText, with: lesson.own?.blanks ?? [:])
        #expect(wordCount(example) <= 80)
        #expect(blankNames(in: ownText) == Set((lesson.own?.blanks ?? [:]).keys))
        for words in lesson.keep ?? [] {
            #expect(example.contains(words))
            #expect(own.contains(words))
        }
        for tappable in lesson.words ?? [] {
            #expect([example, ownText, own].contains { $0.contains(tappable.word) }, "\(tappable.word)")
        }
    }

    /// The lessons are made from the pages in `food-almanac/`, so a sentence that
    /// changes in one place has to change in the other.
    @Test(arguments: try LessonFile.all())
    func lessonSaysWhatTheBookSays(_ file: LessonFile) throws {
        let page = try bookPage(file.folder)
        for sentence in [file.lesson.summary, file.lesson.question.example.text] + file.lesson.example {
            let isInTheBook = page.contains(sentence)
            #expect(isInTheBook, "\(sentence)")
        }
    }

    @Test(arguments: try LessonFile.all())
    func lessonQuestionsCanBeAsked(_ file: LessonFile) {
        let example = file.lesson.question.example
        #expect(example.answer != nil)
        #expect(example.others?.isEmpty == false)
        #expect(example.hint != nil)

        // In one question any choice is right, and in the other a wrong answer
        // shows what they wrote that day. The rest need a hint.
        let own = file.lesson.question.own
        if let own, own.choices == nil {
            #expect(own.answer != nil)
            #expect(own.hint != nil || file.name == "hunger-has-many-causes")
        }

        for question in [example, own].compactMap({ $0 }) {
            #expect(question.text.contains("____") || question.text.hasSuffix("?"))
            let text = [question.text, question.hint, question.says].compactMap { $0 }.joined(separator: " ")
            #expect(blankNames(in: text) == Set((question.blanks ?? [:]).keys))
            if let answer = question.answer {
                #expect(!(question.others ?? []).contains(answer))
            }
        }
    }

    /// Each thing on a mat belongs to one sentence, so its words have to be in the text.
    @Test(arguments: try LessonFile.all())
    func whatStandsUpIsInTheText(_ file: LessonFile) {
        let lesson = file.lesson
        let things = (lesson.mats ?? []).flatMap(\.holds)
        let crowd = lesson.crowd ?? []
        // There is something to put back, or something to try with the crowd.
        #expect(!things.isEmpty || (!crowd.isEmpty && lesson.tryIt != nil))

        let sentences = lesson.example.map { $0.lowercased() }
        for words in things.map({ $0.says ?? $0.word }) + crowd.map({ $0.says ?? $0.word }) {
            #expect(sentences.contains { $0.contains(words.lowercased()) }, "\(words)")
        }
        // Two of the same word on one page would be the same thing twice.
        #expect(Set(things.map(\.word)).count == things.count)
    }

    /// A drawing on a mat, or for each choice of a question, is a file of the page.
    @Test(arguments: try LessonFile.all())
    func everyDrawingIsThere(_ file: LessonFile) {
        let question = file.lesson.question.example
        if let pictures = question.pictures {
            let choices = [question.answer].compactMap { $0 } + (question.others ?? [])
            #expect(Set(pictures.keys) == Set(choices))
        }

        let onMats = (file.lesson.mats ?? []).flatMap(\.holds).compactMap(\.picture)
        for name in onMats + (question.pictures.map { Array($0.values) } ?? []) {
            #expect(isDrawn(name), "\(name)")
        }
    }

    @Test(arguments: try LessonFile.all())
    func movingPictureHasItsWords(_ file: LessonFile) {
        let animation = file.lesson.animation
        let text = (animation.lines.map(\.text) + (animation.drawn ?? [])).joined(separator: " ")
        #expect(!animation.lines.isEmpty)
        #expect(blankNames(in: text) == Set((animation.blanks ?? [:]).keys))
    }

    @Test
    func wordsInHeadlinesLeadToALesson() throws {
        let files = try LessonFile.all()
        let lessons = Set(files.map(\.name))
        let rows = files.flatMap { $0.lesson.words ?? [] }.flatMap { $0.table ?? [] }
        #expect(!rows.isEmpty)
        #expect(rows.allSatisfy { lessons.contains($0.section) })
    }

    @Test
    func everyChapterOpensAndCloses() throws {
        let chapters = try Chapter.all()
        #expect(chapters.map(\.page) == Array(0...5))
        for chapter in chapters {
            #expect(wordCount(chapter.opening.example.joined(separator: " ")) <= 80)
            let own = chapter.opening.own
            #expect(blankNames(in: own.text.joined(separator: " ")) == Set(own.blanks.keys))
            #expect(!chapter.closing.isEmpty)
        }
    }

    @Test
    func everyLessonHasTwoSpareQuestions() throws {
        let questions = try Questions.all()
        let lessons = Set(try LessonFile.all().map(\.name))

        let spare = Dictionary(grouping: questions.spare, by: \.section)
        #expect(Set(spare.keys) == lessons)
        #expect(spare.values.allSatisfy { $0.count == 2 })
        #expect(questions.spare.allSatisfy { $0.others?.count == 2 && $0.hint != nil })

        let page = try bookPage("spare-questions")
        for question in questions.spare {
            let isInTheBook = question.shown.allSatisfy { page.contains($0) }
            #expect(isInTheBook, "\(question.id)")
        }

        let all = questions.spare + questions.challenge
        #expect(Set(all.map(\.id)).count == all.count)
        for question in all {
            #expect(!(question.others ?? []).contains(question.answer), "\(question.id)")
        }
    }

    /// A challenge question is one row in the table of its chapter.
    @Test
    func everyChallengeQuestionIsInItsChapter() throws {
        let files = try LessonFile.all()
        for question in try Questions.all().challenge {
            let file = try #require(files.first { $0.name == question.section }, "\(question.id)")
            let others = question.others ?? []
            #expect(!others.isEmpty, "\(question.id)")

            let row = "| \(question.text) | \(question.answer) | \(others.joined(separator: " / ")) |"
            let isInTheBook = try bookPage(file.folder).contains(row)
            #expect(isInTheBook, "\(question.id)")

            #expect((question.foods ?? []).count <= 4, "\(question.id)")
            for name in question.foods ?? [] {
                #expect(isDrawn(name), "\(name)")
            }
        }
    }

    /// A headline is one row in the table of the last chapter.
    @Test
    func everyHeadlineIsInTheBook() throws {
        let headlines = try Headline.all()
        #expect(headlines.count == 12 && Set(headlines.map(\.headline)).count == 12)
        let page = try bookPage("5-weigh-the-evidence")
        for one in headlines {
            let number = try #require(["kinds-of-studies": 2, "who-was-studied": 3, "big-or-small-risk": 4][one.section])
            let isInTheBook = page.contains("| \(one.headline) | \(one.behind) | \(one.accurate) | \(number) |")
            #expect(isInTheBook, "\(one.headline)")
            #expect(one.question.hasSuffix("?") && page.contains("“\(one.question)”"))
        }
    }

    @Test
    func readersNeverSeeAWordWeDoNotUse() throws {
        let questions = try Questions.all()
        let shown =
            try LessonFile.all().flatMap(\.lesson.shown)
            + Chapter.all().flatMap(\.shown)
            + (questions.spare + questions.challenge).flatMap(\.shown)
            + Headline.all().flatMap { [$0.headline, $0.question, $0.behind, $0.accurate] }
        let unwanted = /\b(healthy|unhealthy|good|bad|should|guilty|too much|too little)\b/.ignoresCase()
        for text in shown {
            let isClean = !text.contains(unwanted)
            #expect(isClean, "\(text)")
        }
    }
}

// MARK: - What the files hold

struct Lesson: Decodable, Sendable {
    let id: String
    let summary: String
    let example: [String]
    let own: OwnText?
    let keep: [String]?
    let mats: [Mat]?
    let crowd: [Crowd]?
    let tryIt: TryIt?
    let question: LessonQuestions
    let words: [TappableWord]?
    let margin: Margin?
    let card: Card?
    let animation: Animation
    let sources: [Source]
    let checked: String

    /// Every text in the lesson that a reader can see.
    var shown: [String] {
        var texts = [summary] + example + (own?.text ?? [])
        for question in [question.example, question.own].compactMap({ $0 }) {
            texts += [question.text, question.answer, question.hint, question.says].compactMap { $0 }
            texts += (question.others ?? []) + (question.choices ?? [])
        }
        for word in words ?? [] {
            texts += [word.says].compactMap { $0 }
            texts += (word.table ?? []).flatMap { [$0.words, $0.means] }
        }
        texts += [margin?.text, card?.title].compactMap { $0 } + (card?.text ?? [])
        texts += animation.lines.map(\.text) + (animation.drawn ?? [])
        texts += (mats ?? []).flatMap { [$0.name] + $0.holds.map(\.word) }
        texts += (crowd ?? []).map(\.word)
        texts += [tryIt?.text, tryIt?.how, tryIt?.right].compactMap { $0 }
        return texts
    }

    struct LessonQuestions: Decodable, Sendable {
        let example: LessonQuestion
        let own: LessonQuestion?
    }

    struct LessonQuestion: Decodable, Sendable {
        let text: String
        let blanks: [String: String]?
        let answer: String?
        let others: [String]?
        let hint: String?
        /// For a question where every choice is right, and what shows after one.
        let choices: [String]?
        let says: String?
        let pictures: [String: String]?
    }

    struct Mat: Decodable, Sendable {
        let name: String
        let holds: [Thing]

        struct Thing: Decodable, Sendable {
            let word: String
            let picture: String?
            let says: String?
        }
    }

    struct Crowd: Decodable, Sendable {
        let count: Int
        let word: String
        let says: String?
    }

    struct TryIt: Decodable, Sendable {
        let text: String
        let how: String
        let right: String
    }

    struct TappableWord: Decodable, Sendable {
        let word: String
        let says: String?
        let table: [Row]?

        struct Row: Decodable, Sendable {
            let words: String
            let means: String
            let section: String
        }
    }

    struct Margin: Decodable, Sendable {
        let text: String
    }

    struct Card: Decodable, Sendable {
        let title: String
        let text: [String]
        let sources: [Source]
    }

    struct Animation: Decodable, Sendable {
        let lines: [Line]
        let drawn: [String]?
        let blanks: [String: String]?

        struct Line: Decodable, Sendable {
            let text: String
        }
    }

    struct Source: Decodable, Sendable {
        let name: String
        let url: String
    }
}

/// A text told with someone's own meal, and an example for each of its blanks.
struct OwnText: Decodable, Sendable {
    let text: [String]
    let blanks: [String: String]
}

/// A lesson and where its file is.
struct LessonFile: Sendable, CustomTestStringConvertible {
    let folder: String
    let name: String
    let lesson: Lesson

    var testDescription: String { name }

    static func all() throws -> [LessonFile] {
        let sections = content.appending(path: "sections")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sections.path(percentEncoded: false))
        return try paths.filter { $0.hasSuffix(".json") }.sorted().map { path in
            let file = sections.appending(path: path)
            return LessonFile(
                folder: file.deletingLastPathComponent().lastPathComponent,
                name: file.deletingPathExtension().lastPathComponent,
                lesson: try JSONDecoder().decode(Lesson.self, from: Data(contentsOf: file))
            )
        }
    }
}

struct Chapter: Decodable {
    let page: Int
    let opening: Opening
    let closing: [String]
    let closingWithOwnMeals: [String]?
    let bowl: Bowl?
    let figure: Figure?

    var shown: [String] {
        var texts = opening.example + opening.own.text + closing + (closingWithOwnMeals ?? [])
        if let bowl {
            texts += [bowl.title, bowl.done] + bowl.mats + bowl.foods.flatMap { [$0.word, $0.hint] }
        }
        if let figure {
            texts += [figure.title, figure.start, figure.note].compactMap { $0 }
            texts += figure.foods.map(\.word) + (figure.places ?? [])
            texts += figure.asks.flatMap { [$0.name] + $0.says + ($0.brings ?? []) }
            texts += figure.package?.shown ?? []
            texts += figure.headline?.shown ?? []
        }
        return texts
    }

    struct Bowl: Decodable {
        let title: String
        let mats: [String]
        let foods: [Food]
        let done: String

        struct Food: Decodable {
            let word: String
            let mat: Int
            let hint: String
        }
    }

    struct Figure: Decodable {
        let title: String
        let start: String?
        let note: String?
        let foods: [Food]
        let places: [String]?
        let package: Package?
        let headline: Headline?
        let asks: [Ask]

        struct Food: Decodable {
            let word: String
        }

        struct Ask: Decodable {
            let name: String
            let says: [String]
            let brings: [String]?
        }

        struct Headline: Decodable {
            let text: String
            let after: String
            let groups: [Group]

            struct Group: Decodable {
                let name: String
            }

            var shown: [String] {
                [text, after] + groups.map(\.name)
            }
        }

        struct Package: Decodable {
            let name: String
            let claim: String
            let symbol: String
            let serving: String
            let table: [Row]
            let rule: String
            let ingredients: String
            let allergens: String

            struct Row: Decodable {
                let name: String
            }

            var shown: [String] {
                [name, claim, symbol, serving] + table.map(\.name) + [rule, ingredients, allergens]
            }
        }
    }

    struct Opening: Decodable {
        let example: [String]
        let own: OwnText
    }

    static func all() throws -> [Chapter] {
        try JSONDecoder().decode([Chapter].self, from: Data(contentsOf: content.appending(path: "chapters.json")))
    }
}

struct Questions: Decodable {
    let spare: [Question]
    let challenge: [Question]

    struct Question: Decodable {
        let id: String
        let section: String
        let text: String
        let answer: String
        let others: [String]?
        let hint: String?
        /// Only a challenge question can have them.
        let foods: [String]?

        var shown: [String] {
            [text, answer] + (others ?? []) + [hint].compactMap { $0 }
        }
    }

    static func all() throws -> Questions {
        try JSONDecoder().decode(Questions.self, from: Data(contentsOf: content.appending(path: "questions.json")))
    }
}

struct Headline: Decodable {
    let headline: String
    let question: String
    let behind: String
    let accurate: String
    let section: String

    static func all() throws -> [Headline] {
        try JSONDecoder().decode([Headline].self, from: Data(contentsOf: content.appending(path: "headlines.json")))
    }
}

struct Badge: Decodable {
    let id: String
    let kind: String
    let page: Int?

    static func knowledge() throws -> [Badge] {
        let file = content.appending(path: "badges/badges.json")
        return try JSONDecoder().decode([Badge].self, from: Data(contentsOf: file)).filter { $0.kind == "knowledge" }
    }
}

// MARK: - Helpers

/// One of the pages the lessons are made from.
private func bookPage(_ name: String) throws -> String {
    try String(contentsOf: content.appending(path: "food-almanac/\(name).md"), encoding: .utf8)
}

/// The names of the blanks in a text, such as `meal` for `{meal}`.
private func blankNames(in text: String) -> Set<String> {
    Set(text.matches(of: /\{(\w+)\}/).map { String($0.1) })
}

private func filled(_ text: String, with blanks: [String: String]) -> String {
    var text = text
    for (name, example) in blanks {
        text = text.replacingOccurrences(of: "{\(name)}", with: example)
    }
    return text
}

/// Whether the page has a drawing with this name.
private func isDrawn(_ name: String) -> Bool {
    let picture = content.deletingLastPathComponent().appending(path: "web/src/pictures/\(name).webp")
    return FileManager.default.fileExists(atPath: picture.path(percentEncoded: false))
}

private func wordCount(_ text: String) -> Int {
    text.split(separator: " ").count
}

/// The `content` folder, found from where this file is.
private let content = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
    .appending(path: "content")
