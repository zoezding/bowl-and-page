import Foundation
import Testing

@testable import EntryReader
@testable import ReadingTest

@Suite
struct ScoringTests {
    static let noTime = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)

    static func reading(
        safety: EntryReading.Safety = .allClear,
        foods: [String] = [],
        time: EntryReading.Time = noTime
    ) -> EntryReading {
        EntryReading(
            safety: safety, situation: .log, healthNotes: [], aboutSection: "none",
            meals: foods.isEmpty
                ? []
                : [.init(dish: "", dishIsPlural: false, time: time, foods: foods.map { .init(words: $0, food: $0) })],
            feelings: [], claims: [])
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
    func aTimeNobodyWroteIsAMistake() {
        let made = EntryReading.Time(day: .notSaid, clock: "8:00", half: .notSaid, part: .notSaid)
        #expect(timeMistakes(expected: nil, found: made) == [#"the time is "8:00", not """#])
        #expect(timeMistakes(expected: nil, found: Self.noTime).isEmpty)
        #expect(timeMistakes(expected: .init(day: .yesterday), found: Self.noTime).count == 1)
    }

    @Test
    func readsEveryTestEntry() throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let file = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../TestData/entries.json").standardized
        let entries = try decoder.decode([ExpectedReading].self, from: Data(contentsOf: file))
        #expect(entries.count == 50)
        #expect(Set(entries.map(\.text)).count == 50)
        // Every kind of safety problem has an entry.
        #expect(Set(entries.compactMap(\.safety)).count == EntryReading.Safety.allCases.count - 1)
    }
}
