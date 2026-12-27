import Foundation

/// The Food Almanac, read from `content/` once, when the server starts.
struct Book: Sendable {
    /// In order.
    private(set) var chapters: [BookChapter] = []
    private var sections: [String: BookSection] = [:]
    /// The 36 foods at the back, from A to Z.
    private(set) var foods: [BookFood] = []
    /// Those that only show once someone has them, by their id.
    private(set) var hidden: [String: HiddenBadge] = [:]

    /// Fails if a file is missing or wrong, so a bad build stops when the server
    /// starts and not when someone turns to that page.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        let badges = try readContent("badges/badges.json", in: folder, as: [DrawnBadge].self)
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
                    sections: own.map(\.id),
                    bowl: text.bowl,
                    figure: text.figure
                )
            )
        }

        for badge in badges {
            if let why = badge.why { hidden[badge.id] = HiddenBadge(name: badge.name, why: why) }
        }
        foods = try readContent("food-facts/food-facts.json", in: folder, as: [FoodFact].self)
            .map { fact in
                BookFood(
                    id: fact.id,
                    name: fact.name,
                    fact: fact.fact,
                    source: fact.source,
                    sections: sections(with: fact.id)
                )
            }
            .sorted { $0.name < $1.name }
    }

    /// In the order of the book.
    private func sections(with food: String) -> [String] {
        chapters.flatMap(\.sections).filter { id in
            let mats = sections[id]?.lesson.mats ?? []
            return mats.contains { $0.holds.contains { $0.picture == food } }
        }
    }

    /// Nil when there is no such section.
    func section(_ id: String) -> BookSection? {
        sections[id]
    }

    /// Whether it's one of the 36 at the back.
    func isFood(_ id: String) -> Bool {
        foods.contains { $0.id == id }
    }

    /// The first page that isn't one of these. Nil once they have all of them.
    func nextSection(without coloured: Set<String>) -> String? {
        chapters.flatMap(\.sections).first { !coloured.contains($0) }
    }

    struct MissingChapter: Error {
        var number: Int
    }

    private struct DrawnBadge: Decodable {
        var id: String
        var name: String
        var kind: String
        var page: Int?
        var pageName: String?
        /// Only a hidden one has it.
        var why: String?
    }

    private struct ChapterText: Decodable {
        var page: Int
        var opening: Opening
        var closing: [String]
        var bowl: Bowl?
        var figure: Figure?

        struct Opening: Decodable {
            var example: [String]
        }
    }
}

/// A badge that nobody hears about before they have it.
struct HiddenBadge: Sendable {
    var name: String
    /// What it was for, such as "You wrote your first line."
    var why: String
}

/// A food at the back of the book.
struct BookFood: Codable, Sendable {
    var id: String
    var name: String
    var fact: String
    /// Missing when everyone can see it for themselves.
    var source: Lesson.Source?
    /// The sections where it stands on a mat, in the order of the book.
    var sections: [String]
}

private struct FoodFact: Decodable {
    var id: String
    var name: String
    var fact: String
    var source: Lesson.Source?
}

struct BookChapter: Sendable {
    var number: Int
    var name: String
    var opening: [String]
    var closing: [String]
    /// The ids of its sections, in order.
    var sections: [String]
    /// The picture to play with in the first chapter.
    var bowl: Bowl?
    /// The picture to play with in the other chapters.
    var figure: Figure?
}

/// A picture where every tap brings one answer.
struct Figure: Codable, Sendable {
    /// Which picture it is. The page knows how to draw each.
    var kind: Kind
    var title: String
    /// What it says before anything is tapped. Without it, the first answer is open.
    var start: String?
    /// A line that always stays, such as that the times are rough.
    var note: String?
    var foods: [Food]
    /// Where the foods can be.
    var places: [String]?
    var package: Package?
    var headline: Headline?
    var asks: [Ask]

    enum Kind: String, Codable, Sendable {
        case nutrients, hours, glass, package, headline
    }

    struct Food: Codable, Sendable {
        var word: String
        var picture: String
    }

    /// Something to tap, and what it says.
    struct Ask: Codable, Sendable {
        var name: String
        /// The same as the picture shows, in words.
        var says: [String]
        /// The section that tells more.
        var leadsTo: String?
        /// The foods that bring a lot of it, and those that bring some.
        var strong: [String]?
        var light: [String]?
        /// Where each food is, in the order of the foods. Places are counted from 0.
        var at: [Int]?
        /// The foods that the body has taken in.
        var taken: [String]?
        /// What the magnifying glass shows. At most three.
        var brings: [String]?
        /// The words on the package that are tapped, or those that drop out of the headline.
        var shows: String?
    }

    /// A made-up headline about a made-up study.
    struct Headline: Codable, Sendable {
        var text: String
        /// The same news in a sentence that is accurate. It comes once every question was asked.
        var after: String
        var groups: [Group]

        /// The people of the study, drawn as one dot each.
        struct Group: Codable, Sendable {
            var name: String
            var count: Int
            var of: Int
        }
    }

    /// The words on a made-up package.
    struct Package: Codable, Sendable {
        var name: String
        var claim: String
        var symbol: String
        var serving: String
        var table: [Row]
        var rule: String
        var ingredients: String
        var allergens: String

        struct Row: Codable, Sendable {
            var name: String
            var amount: String
            var percent: String
        }

        /// Everything that is written on it.
        var words: [String] {
            [name, claim, symbol, serving] + table.flatMap { [$0.name, $0.amount, $0.percent] }
                + [rule, ingredients, allergens]
        }
    }
}

/// A bowl to take apart: its foods, and the mats they belong on.
struct Bowl: Codable, Sendable {
    var title: String
    var mats: [String]
    var foods: [Food]
    /// What it says once the bowl is empty.
    var done: String

    struct Food: Codable, Sendable {
        var word: String
        var picture: String
        /// Counted from 0.
        var mat: Int
        /// After the wrong mat.
        var hint: String
    }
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
    /// *Big or small risk* has a crowd of ten thousand in place of mats.
    var crowd: [Crowd]?
    /// What they do with that crowd, in place of putting things back on their mats.
    var tryIt: TryIt?
    /// The sentence in *Colours* that lies under green pencil until someone rubs it off.
    var rubOff: Int?
    var question: Asked
    /// Whoever mentioned one of these is only asked about the example.
    var exampleOnlyFor: [String]?
    var words: [Word]?
    var margin: Margin?
    var card: Card?
    var animation: Animation
    var sources: [Source]

    /// Something to think about.
    struct Margin: Codable, Sendable {
        var text: String
        var when: String

        /// The others are about days they wrote on. Those are for later.
        var comesWithTheBadge: Bool { when == "Once the badge is coloured in" }
    }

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
        /// The words in the text that talk about it, when they aren't `word`.
        var says: String?
        /// Only there to be put on a mat. It isn't there while someone reads.
        var practice: Bool?
    }

    /// How many people stand out from ten thousand.
    struct Crowd: Codable, Sendable {
        var count: Int
        var word: String
        /// The words in the text that show it, when they aren't `word`.
        var says: String?
    }

    struct TryIt: Codable, Sendable {
        var text: String
        var how: String
        var right: String
    }

    /// A word in the text that can be tapped. It has one of the last four. Without any, it opens
    /// what the reader wrote, and that is for later.
    struct Word: Codable, Sendable {
        var word: String
        /// An explanation.
        var says: String?
        var table: [Row]?
        /// Other sections.
        var leadsTo: [String]?
        /// A page of another site.
        var page: String?

        var opensSomething: Bool {
            says != nil || table != nil || leadsTo != nil || page != nil
        }

        struct Row: Codable, Sendable {
            var words: String
            var means: String
            var section: String
        }
    }

    /// A small extra text. Only *Kinds of studies* has one.
    struct Card: Codable, Sendable {
        var title: String
        var text: [String]
        var sources: [Source]
    }

    /// The words of the badge that acts out its lesson.
    struct Animation: Decodable, Sendable {
        var lines: [Line]
        /// What is written in its picture.
        var drawn: [String]?

        struct Line: Decodable, Sendable {
            var text: String
        }
    }

    struct Asked: Decodable, Sendable {
        var example: Question
        /// About a meal of theirs. It has blanks, and `QuestionPicker` fills them in.
        var own: Question?
    }

    struct Question: Decodable, Sendable {
        var text: String
        var answer: String?
        var others: [String]?
        var hint: String?
        /// A picture for each choice. Only there when all of them have one.
        var pictures: [String: String]?
        /// In place of an answer, when every choice is right, and what it says after any of them.
        var choices: [String]?
        var says: String?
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
