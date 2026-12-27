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

    /// Every entry remembers what read it, so we can tell later which ones an older version sorted.
    @Test
    func theVersionChangesWithWhatWeSend() {
        func version(model: String = "claude-haiku-5-5", foods: [KnownFood]) -> String {
            ClaudeEntryReader(apiKey: "none", model: model, foods: foods, sections: []).version
        }
        #expect(version(foods: foods) == version(foods: foods))
        #expect(version(foods: foods) != version(foods: [foods[0]]))
        #expect(version(foods: foods).hasPrefix("claude-haiku-5-5 "))
        #expect(version(foods: foods).count == "claude-haiku-5-5 3f2a9c1e".count)
    }

    @Test
    func thePromptNamesEveryFood() {
        #expect(prompt(foods: foods).contains("beef: Beef, steak\negg: Egg"))
    }

    /// Whoever adds a kind also has to tell Claude what it means.
    @Test
    func thePromptExplainsEveryKind() {
        let kinds =
            EntryReading.Safety.allCases.map(\.rawValue)
            + EntryReading.Situation.allCases.map(\.rawValue)
            + EntryReading.Question.allCases.map(\.rawValue)
        let prompt = prompt(foods: foods)
        for kind in kinds {
            #expect(prompt.contains("- \(kind): "), "\(kind) isn't explained")
        }
    }

    @Test
    func theRequestIsValidWhateverTheEntrySays() throws {
        let entry = "He said \"hi\"\nback\\slash 🍕"
        let reader = ClaudeEntryReader(apiKey: "secret-key", model: "some-model", foods: foods, sections: ["iron"])
        let body = reader.requestBody(for: entry)
        let request = try #require(JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any])

        #expect(request["model"] as? String == "some-model")
        let messages = try #require(request["messages"] as? [[String: Any]])
        #expect(messages.count == 1)
        #expect(messages.first?["content"] as? String == entry)
        // The key goes in a header, so it can't end up in anything we print.
        #expect(!body.contains("secret-key"))
    }

    /// Only the instructions. What someone wrote comes after them, and isn't remembered.
    @Test
    func claudeRemembersTheInstructionsForAnHour() throws {
        let reader = ClaudeEntryReader(apiKey: "", foods: foods, sections: ["iron"])
        let body = Data(reader.requestBody(for: "Toast").utf8)
        let request = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])

        let system = try #require(request["system"] as? [[String: Any]])
        #expect(system.count == 1)
        #expect(system.first?["text"] as? String == prompt(foods: foods))
        #expect(system.first?["cache_control"] as? [String: String] == ["type": "ephemeral", "ttl": "1h"])
        let messages = try #require(request["messages"] as? [[String: String]])
        #expect(messages == [["role": "user", "content": "Toast"]])
    }
}
