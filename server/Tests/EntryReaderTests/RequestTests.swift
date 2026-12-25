import Foundation
import Testing

@testable import EntryReader

@Suite
struct RequestTests {
    let foods = [KnownFood(id: "beef", name: "Beef", also: ["steak"]), KnownFood(id: "egg", name: "Egg")]

    @Test
    func theShapeAsksForEveryFieldAndNothingElse() throws {
        let shape = try JSONSerialization.jsonObject(
            with: Data(answerShape(foods: foods, sections: ["iron"]).utf8))
        var objects = 0
        func check(_ value: Any) {
            if let list = value as? [Any] { list.forEach(check) }
            guard let object = value as? [String: Any] else { return }
            if object["type"] as? String == "object" {
                objects += 1
                let properties = object["properties"] as? [String: Any] ?? [:]
                #expect(Set(object["required"] as? [String] ?? []) == Set(properties.keys))
                #expect(object["additionalProperties"] as? Bool == false)
            }
            object.values.forEach(check)
        }
        check(shape)
        // The answer, a meal, its food, a feeling, a claim, and the two times.
        #expect(objects == 7)
    }

    @Test
    func claudeLooksAtSafetyFirst() throws {
        let shape = answerShape(foods: foods, sections: [])
        let safety = try #require(shape.range(of: #""safety""#))
        let meals = try #require(shape.range(of: #""meals""#))
        #expect(safety.lowerBound < meals.lowerBound)
    }

    @Test
    func theFoodsAreAFixedList() {
        let shape = answerShape(foods: foods, sections: ["iron"])
        #expect(shape.hasSuffix(#""$defs":{"food":{"type":"string","enum":["beef","egg","unknown"]}}}"#))
        #expect(shape.contains(#""enum":["none","iron"]"#))
    }

    @Test
    func thePromptNamesEveryFood() {
        #expect(prompt(foods: foods).contains("beef: Beef, steak\negg: Egg"))
    }

    @Test
    func anEntryCannotBreakOutOfTheRequest() throws {
        let entry = "He said \"hi\"\nback\\slash"
        let read = try JSONDecoder().decode(String.self, from: Data(quoted(entry).utf8))
        #expect(read == entry)
    }
}
