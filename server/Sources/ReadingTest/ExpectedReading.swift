import EntryReader

/// One line of `TestData/entries.json`: a made-up entry and the right answer.
///
/// What is left out has to be "nothing". A food can be written as
/// - `beef`: has to be there
/// - `lettuce|greens`: either is right
/// - `broth?`: may be missing
struct ExpectedReading: Decodable, Sendable {
    var text: String
    var safety: EntryReading.Safety?
    /// `not_eaten|maybe_not_eaten` accepts either.
    var situation: String?
    var question: EntryReading.Question?
    /// Only for an entry that isn't.
    var inEnglish: Bool?
    var healthNotes: [EntryReading.HealthNote]?
    /// Any of these lessons is right.
    var aboutSection: [String]?
    var meals: [Meal]?
    var feelings: [Feeling]?
    var claims: [Claim]?
    /// Parts the site doesn't use here, or that people could fairly read in more than one way.
    var notChecked: [Part]?

    enum Part: String, Decodable, Sendable {
        case inEnglish = "in_english"
        case healthNotes = "health_notes"
        case aboutSection = "about_section"
        case question, meals, feelings
    }

    struct Meal: Decodable, Sendable {
        var foods: [String]
        var time: Time?
    }
    struct Feeling: Decodable, Sendable {
        var kind: EntryReading.Feeling.Kind
        var meal: Int
        var time: Time?
    }
    struct Claim: Decodable, Sendable {
        var food: String
        var saysAvoid: Bool
        var aboutDieting: Bool?
    }
    struct Time: Decodable, Sendable {
        var day: EntryReading.Time.Day?
        var clock: String?
        var half: EntryReading.Time.Half?
        var part: EntryReading.Time.Part?
    }
}
