import Foundation

struct Food: Decodable, Sendable {
    var id: String
    var name: String
    var also: [String]?
}

/// What the first badges need: the foods, the emergencies, and the lessons of the book.
struct FirstBadgeContent: Sendable {
    var foods: FoodFinder
    var emergency: EmergencyContent
    var book: Book

    /// Fails if a file is missing or wrong, so a bad build stops when the server
    /// starts and not when someone writes a meal.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL, book: Book) throws {
        foods = FoodFinder(foods: try readContent("foods.json", in: folder, as: [Food].self))
        emergency = try readContent("emergency.json", in: folder, as: EmergencyContent.self)
        self.book = book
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
