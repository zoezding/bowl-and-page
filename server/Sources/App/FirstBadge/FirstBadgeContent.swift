import Foundation

struct Food: Decodable, Sendable {
    var id: String
    var name: String
    var also: [String]?
}

/// The parts of `content/` that the first badges need, read once when the server starts.
struct FirstBadgeContent: Sendable {
    var foods: FoodFinder
    var badges: [String: BadgeContent] = [:]
    var emergency: EmergencyContent

    /// Fails if a file is missing or wrong, so a bad build stops when the server
    /// starts and not when someone writes a meal.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        func read<Value: Decodable>(_ path: String, as type: Value.Type) throws -> Value {
            try JSONDecoder().decode(type, from: Data(contentsOf: folder.appending(path: path)))
        }

        foods = FoodFinder(foods: try read("foods.json", as: [Food].self))
        emergency = try read("emergency.json", as: EmergencyContent.self)

        let names = try read("badges/badges.json", as: [BadgeName].self)
        for (id, chapter) in Self.chapters {
            guard let name = names.first(where: { $0.id == id })?.name else {
                throw MissingBadge(id: id)
            }
            let lesson = try read("sections/\(chapter)/\(id).json", as: FirstLesson.self)
            badges[id] = BadgeContent(name: name, lesson: lesson)
        }
    }

    /// The six badges that food can bring, and the chapter each lesson is in.
    private static let chapters = [
        "water": "1-what-it-does",
        "fats": "1-what-it-does",
        "the-route": "2-inside-your-body",
        "iron": "3-what-you-cant-see",
        "bones": "3-what-you-cant-see",
        "colours": "3-what-you-cant-see",
    ]

    struct MissingBadge: Error {
        var id: String
    }

    private struct BadgeName: Decodable {
        var id: String
        var name: String
    }
}

struct BadgeContent: Sendable {
    var name: String
    var lesson: FirstLesson

    /// In alphabetical order, so the place of a choice gives nothing away.
    var choices: [String] {
        (lesson.question.example.others + [lesson.question.example.answer]).sorted {
            $0.lowercased() < $1.lowercased()
        }
    }
}

/// The fields of a lesson that we use. `content/sections/README.md` lists them all.
struct FirstLesson: Decodable, Sendable {
    var summary: String
    var example: [String]
    var question: Asked
    var sources: [Source]

    struct Asked: Decodable, Sendable {
        var example: Question
    }

    struct Question: Decodable, Sendable {
        var text: String
        var answer: String
        var others: [String]
        var hint: String
    }

    struct Source: Codable, Sendable {
        var name: String
        var url: String
    }
}

struct EmergencyContent: Decodable, Sendable {
    var reply: String
    var phrases: [String]
    /// Sentences the tests read.
    var shouldMatch: [String]
    var shouldNotMatch: [String]

    func isIn(_ sentence: String) -> Bool {
        // Phones write a curly apostrophe.
        let plain = sentence.lowercased().replacing("’", with: "'")
        return phrases.contains { plain.contains($0) }
    }
}
