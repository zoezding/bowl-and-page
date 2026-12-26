import Foundation

/// The Food Almanac, read from `content/` once, when the server starts.
struct Book: Sendable {
    /// The chapters that readers can open. The other sections are read too, because
    /// the first badge asks some of their questions.
    static let openChapters: Set<Int> = [0]

    private var chapters: [BookChapter] = []
    private var sections: [String: BookSection] = [:]

    /// Fails if a file is missing or wrong, so a bad build stops when the server
    /// starts and not when someone turns to that page.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        let badges = try readContent("badges/badges.json", in: folder, as: [KnowledgeBadge].self)
        let folders = try FileManager.default.contentsOfDirectory(
            atPath: folder.appending(path: "sections").path(percentEncoded: false)
        )

        for text in try readContent("chapters.json", in: folder, as: [ChapterText].self) {
            // A folder starts with the number of its chapter: `0-whats-on-the-plate`.
            guard let place = folders.first(where: { $0.hasPrefix("\(text.page)-") }) else {
                throw MissingChapter(number: text.page)
            }
            // Badges are in the order of the book.
            let own = badges.filter { $0.kind == "knowledge" && $0.page == text.page }
            for badge in own {
                sections[badge.id] = BookSection(
                    chapter: text.page,
                    name: badge.name,
                    lesson: try readContent("sections/\(place)/\(badge.id).json", in: folder, as: Lesson.self)
                )
            }
            chapters.append(
                BookChapter(
                    number: text.page,
                    name: own.first?.pageName ?? "",
                    opening: text.opening.example,
                    closing: text.closing,
                    sections: own.map(\.id)
                )
            )
        }
    }

    /// Nil when there is no such chapter, or it isn't open yet.
    func openChapter(_ number: Int) -> BookChapter? {
        chapters.first { $0.number == number && Self.openChapters.contains(number) }
    }

    /// Nil when there is no such section, or its chapter isn't open yet.
    func openSection(_ id: String) -> BookSection? {
        section(id).flatMap { Self.openChapters.contains($0.chapter) ? $0 : nil }
    }

    /// Any section, open or not.
    func section(_ id: String) -> BookSection? {
        sections[id]
    }

    struct MissingChapter: Error {
        var number: Int
    }

    private struct KnowledgeBadge: Decodable {
        var id: String
        var name: String
        var kind: String
        var page: Int?
        var pageName: String?
    }

    private struct ChapterText: Decodable {
        var page: Int
        var opening: Opening
        var closing: [String]

        struct Opening: Decodable {
            var example: [String]
        }
    }
}

struct BookChapter: Sendable {
    var number: Int
    var name: String
    var opening: [String]
    var closing: [String]
    /// The ids of its sections, in order.
    var sections: [String]
}

struct BookSection: Sendable {
    var chapter: Int
    var name: String
    var lesson: Lesson

    /// In alphabetical order, so the place of a choice gives nothing away.
    var choices: [String] {
        let question = lesson.question.example
        return ([question.answer].compactMap(\.self) + (question.others ?? [])).sorted {
            $0.lowercased() < $1.lowercased()
        }
    }
}

/// The fields of a lesson that we use. `content/sections/README.md` lists them all.
struct Lesson: Decodable, Sendable {
    var summary: String
    var example: [String]
    var mats: [Mat]?
    var question: Asked
    var sources: [Source]

    struct Mat: Codable, Sendable {
        var name: String
        /// How wide it is next to the others, when that means something.
        var share: Int?
        /// It lies next to the row of mats, like the glass next to the plate.
        var beside: Bool?
        var holds: [Thing]
    }

    /// Something that stands on a mat.
    struct Thing: Codable, Sendable {
        var word: String
        /// A file in `web/src/pictures/`. Without one, it is a card with the word on it.
        var picture: String?
        /// The words in the text that make it stand up, when they aren't `word`.
        var says: String?
    }

    struct Asked: Decodable, Sendable {
        var example: Question
    }

    struct Question: Decodable, Sendable {
        var text: String
        var answer: String?
        var others: [String]?
        var hint: String?
        /// A picture for each choice. Only there when all of them have one.
        var pictures: [String: String]?
    }

    struct Source: Codable, Sendable {
        var name: String
        var url: String
    }
}

/// Reads one JSON file of `content/`.
func readContent<Value: Decodable>(_ path: String, in folder: URL, as type: Value.Type) throws -> Value {
    try JSONDecoder().decode(type, from: Data(contentsOf: folder.appending(path: path)))
}
