import Foundation
import Hummingbird

/// The addresses of the Food Almanac. They are the same for everyone, and save nothing.
/// `openapi.yaml` describes them.
func addBookRoutes(to router: Router<AppRequestContext>, book: Book) {
    router.get("/api/chapters") { _, _ in
        book.chapters.map { ChapterReply($0, in: book) }
    }

    router.get("/api/foods") { _, _ in
        book.foods
    }

    router.get("/api/sections/{section}") { _, context -> SectionReply in
        guard
            let id = context.parameters.get("section"),
            let section = book.section(id)
        else {
            throw HTTPError(.notFound)
        }
        return SectionReply(id: id, section)
    }

    // Not in the section, because these words say more about the answer than its text does.
    router.get("/api/animations/{section}") { _, context -> AnimationReply in
        guard
            let id = context.parameters.get("section"),
            let animation = book.section(id)?.lesson.animation
        else {
            throw HTTPError(.notFound)
        }
        return AnimationReply(spoken: animation.lines.map(\.text), written: animation.drawn ?? [])
    }

    router.post("/api/answers") { request, context -> AnswerReply in
        let answer = try await request.decode(as: NewAnswer.self, context: context)
        guard book.section(answer.badge) != nil else {
            throw HTTPError(.notFound)
        }
        guard let reply = book.reply(to: answer) else {
            throw HTTPError(.unprocessableContent, message: "no_such_choice")
        }
        return reply
    }
}

/// Every page of the book is the same file. The browser sees from the address what to show.
///
/// - Parameter pageFolder: the built page. In development there is none, and Vite sends the page.
func addBookPages(to router: Router<AppRequestContext>, book: Book, pageFolder: String) {
    let file = URL(filePath: pageFolder).appending(path: "index.html")
    let page = (try? Data(contentsOf: file)).map { ByteBuffer(bytes: $0) }

    @Sendable func send() throws -> Response {
        guard let page else {
            throw HTTPError(.notFound)
        }
        return Response(
            status: .ok,
            headers: [.contentType: "text/html; charset=utf-8"],
            body: ResponseBody(byteBuffer: page)
        )
    }

    router.get("/almanac") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/cover") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/foods") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/foods/{food}") { _, context -> Response in
        guard let id = context.parameters.get("food"), book.foods.contains(where: { $0.id == id }) else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
    // Readers count chapters from 1.
    router.get("/almanac/chapters/{number}") { _, context -> Response in
        guard
            let number = context.parameters.get("number", as: Int.self),
            book.chapters.contains(where: { $0.number == number - 1 })
        else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
    router.get("/almanac/{section}") { _, context -> Response in
        guard let id = context.parameters.get("section"), book.section(id) != nil else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
}

struct ChapterReply: ResponseEncodable {
    var number: Int
    var name: String
    var opening: [String]
    var closing: [String]
    var sections: [Entry]
    var bowl: Bowl?
    var figure: Figure?

    struct Entry: Encodable {
        var id: String
        var name: String
    }

    init(_ chapter: BookChapter, in book: Book) {
        number = chapter.number
        name = chapter.name
        opening = chapter.opening
        closing = chapter.closing
        bowl = chapter.bowl
        figure = chapter.figure
        sections = chapter.sections.compactMap { id in
            book.section(id).map { Entry(id: id, name: $0.name) }
        }
    }
}

/// A section as readers get it. It never says which choice is right, and has no hint.
struct SectionReply: ResponseEncodable {
    var id: String
    var chapter: Int
    var name: String
    var summary: String
    var text: [String]
    var mats: [Lesson.Mat]
    var crowd: [Lesson.Crowd]?
    var tryIt: Lesson.TryIt?
    var rubOff: Int?
    var words: [Lesson.Word]
    var question: String
    var choices: [Choice]
    var card: Lesson.Card?
    var sources: [Lesson.Source]

    struct Choice: Encodable {
        var word: String
        var picture: String?
    }

    init(id: String, _ section: BookSection) {
        let lesson = section.lesson
        let question = lesson.question.example
        self.id = id
        chapter = section.chapter
        name = section.name
        summary = lesson.summary
        text = lesson.example
        mats = lesson.mats ?? []
        crowd = lesson.crowd
        tryIt = lesson.tryIt
        rubOff = lesson.rubOff
        words = (lesson.words ?? []).filter(\.opensSomething)
        self.question = question.text
        choices = section.choices.map { Choice(word: $0, picture: question.pictures?[$0]) }
        card = lesson.card
        sources = lesson.sources
    }
}

struct AnimationReply: ResponseEncodable {
    var spoken: [String]
    var written: [String]
}

struct NewAnswer: Decodable {
    var badge: String
    var choice: String
}

struct AnswerReply: ResponseEncodable {
    var right: Bool
    /// After a wrong answer.
    var hint: String?
    /// After the right answer.
    var lesson: [String]?
    var sources: [Lesson.Source]?
}

extension Book {
    /// Nil when there is no such badge, or it has no such choice.
    func reply(to answer: NewAnswer) -> AnswerReply? {
        guard let section = section(answer.badge), section.choices.contains(answer.choice) else {
            return nil
        }
        let question = section.lesson.question.example
        if answer.choice == question.answer {
            return AnswerReply(right: true, lesson: section.lesson.example, sources: section.lesson.sources)
        }
        return AnswerReply(right: false, hint: question.hint)
    }
}
