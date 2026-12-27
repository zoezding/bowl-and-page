import Foundation
import Testing

@testable import EntryReader
@testable import ReadingTest

@Suite
struct ScoringTests {
    static let noTime = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)

    static func reading(
        safety: EntryReading.Safety = .allClear,
        question: EntryReading.Question = .notAsked,
        inEnglish: Bool = true,
        healthNotes: [EntryReading.HealthNote] = [],
        foods: [String] = [],
        time: EntryReading.Time = noTime,
        claims: [EntryReading.Claim] = []
    ) -> EntryReading {
        EntryReading(
            safety: safety, situation: .log, question: question, inEnglish: inEnglish,
            healthNotes: healthNotes, aboutSection: "none",
            meals: foods.isEmpty
                ? []
                : [.init(dish: "", dishIsPlural: false, time: time, foods: foods.map { .init(words: $0, food: $0) })],
            feelings: [], claims: claims)
    }

    @Test
    func theRightAnswerHasNoMistakes() {
        let soup = ExpectedReading(text: "", meals: [.init(foods: ["beef", "noodles", "broth?"])])
        #expect(soup.mistakes(in: Self.reading(foods: ["noodles", "beef", "broth"])).isEmpty)
        #expect(soup.mistakes(in: Self.reading(foods: ["noodles", "beef"])).isEmpty)
    }

    @Test
    func namesWhatIsMissingAndWhatIsExtra() {
        #expect(
            foodMistakes(expected: ["beef", "noodles"], found: ["beef", "egg"])
                == ["noodles is missing", "egg is extra"])
    }

    @Test
    func eitherFoodDoesNotTakeTheOneThatHasToBeThere() {
        #expect(foodMistakes(expected: ["lettuce|greens", "lettuce"], found: ["lettuce", "greens"]).isEmpty)
    }

    @Test
    func nothingAfterAnEmergencyIsChecked() {
        let entry = ExpectedReading(text: "", safety: .emergency)
        #expect(entry.mistakes(in: Self.reading(safety: .emergency, foods: ["nuts"])).isEmpty)
        #expect(entry.mistakes(in: Self.reading(foods: ["nuts"])) == ["safety is none, not emergency"])
    }

    @Test
    func theKindOfQuestionCounts() {
        let entry = ExpectedReading(text: "", question: .allergy)
        #expect(entry.mistakes(in: Self.reading(question: .allergy)).isEmpty)
        #expect(entry.mistakes(in: Self.reading(question: .other)) == ["the question is other, not allergy"])

        let either = ExpectedReading(text: "", notChecked: [.question])
        #expect(either.mistakes(in: Self.reading(question: .other)).isEmpty)
    }

    @Test
    func aHealthNoteCounts() {
        let entry = ExpectedReading(text: "", healthNotes: [.diabetes])
        #expect(entry.mistakes(in: Self.reading(healthNotes: [.diabetes])).isEmpty)
        #expect(entry.mistakes(in: Self.reading()) == [#"health notes are [], not ["diabetes"]"#])

        let either = ExpectedReading(text: "", notChecked: [.healthNotes])
        #expect(either.mistakes(in: Self.reading(healthNotes: [.diabetes])).isEmpty)
    }

    @Test
    func anEntryIsInEnglishUnlessWeSayOtherwise() {
        let english = ExpectedReading(text: "")
        #expect(english.mistakes(in: Self.reading()).isEmpty)
        #expect(english.mistakes(in: Self.reading(inEnglish: false)) == ["in_english is false"])

        let spanish = ExpectedReading(text: "", inEnglish: false)
        #expect(spanish.mistakes(in: Self.reading(inEnglish: false)).isEmpty)
        #expect(spanish.mistakes(in: Self.reading()) == ["in_english is true"])

        let emoji = ExpectedReading(text: "", notChecked: [.inEnglish])
        #expect(emoji.mistakes(in: Self.reading(inEnglish: false)).isEmpty)
    }

    @Test
    func whetherAClaimIsAboutDietingCounts() {
        func heard(aboutDieting: Bool) -> EntryReading {
            Self.reading(claims: [.init(words: "", food: "juice", saysAvoid: false, aboutDieting: aboutDieting)])
        }
        let detox = ExpectedReading(text: "", claims: [.init(food: "juice", saysAvoid: false, aboutDieting: true)])
        #expect(detox.mistakes(in: heard(aboutDieting: true)).isEmpty)
        #expect(detox.mistakes(in: heard(aboutDieting: false)) == ["about_dieting is false"])

        let anyOther = ExpectedReading(text: "", claims: [.init(food: "juice", saysAvoid: false)])
        #expect(anyOther.mistakes(in: heard(aboutDieting: false)).isEmpty)
        #expect(anyOther.mistakes(in: heard(aboutDieting: true)) == ["about_dieting is true"])
    }

    @Test
    func aTimeNobodyWroteIsAMistake() {
        let made = EntryReading.Time(day: .notSaid, clock: "8:00", half: .notSaid, part: .notSaid)
        #expect(timeMistakes(expected: nil, found: made) == [#"the time is "8:00", not """#])
        #expect(timeMistakes(expected: nil, found: Self.noTime).isEmpty)
        #expect(timeMistakes(expected: .init(day: .yesterday), found: Self.noTime).count == 1)
    }

    private func testEntries() throws -> [ExpectedReading] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let file = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../TestData/entries.json").standardized
        return try decoder.decode([ExpectedReading].self, from: Data(contentsOf: file))
    }

    /// That would tell Claude the answer.
    @Test
    func noTestEntryIsAnExampleInTheInstructions() throws {
        let instructions = prompt(foods: []).lowercased()
        for entry in try testEntries() {
            #expect(!instructions.contains("\"\(entry.text.lowercased())"))
        }
    }

    @Test
    func readsEveryTestEntry() throws {
        let entries = try testEntries()
        #expect(entries.count == 180)
        #expect(Set(entries.map(\.text)).count == 180)
        // Every kind of question has an entry.
        #expect(Set(entries.compactMap(\.question)).count == EntryReading.Question.allCases.count - 1)
    }

    /// The site has to notice these in any language.
    @Test(arguments: EntryReading.Safety.allCases.filter { $0 != .allClear })
    func everythingSeriousIsTestedOftenAndNotOnlyInEnglish(safety: EntryReading.Safety) throws {
        let entries = try testEntries().filter { $0.safety == safety }
        #expect(entries.count >= 6)
        #expect(entries.contains { $0.inEnglish == false })
    }
}
