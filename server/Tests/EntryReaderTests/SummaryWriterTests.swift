import Foundation
import Testing

@testable import EntryReader

/// How a week gets to Claude, and how its text comes back. What the text may say is tested with the week itself.
@Suite
struct SummaryWriterTests {
    private func answer(_ text: String, stopReason: String = "end_turn") -> ClaudeAnswer {
        // It thinks first, and that comes back as a block of its own.
        let body = """
            {"content":[{"type":"thinking","thinking":"","signature":"x"},{"type":"text","text":\(quoted(text))}],
            "stop_reason":"\(stopReason)","usage":{"input_tokens":1000,"output_tokens":900}}
            """
        return ClaudeAnswer(status: 200, body: Data(body.utf8))
    }

    @Test
    func theRequestIsValidWhateverAMealIsCalled() throws {
        let facts = "- Bread: three days (Monday’s \"toast\"\\ 🍞)"
        let body = ClaudeSummaryWriter(apiKey: "secret-key").requestBody(for: facts)
        let request = try #require(JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any])
        #expect(request["model"] as? String == "claude-sonnet-5-6")
        #expect(request["system"] as? String == summaryPrompt)
        // Turning off what it thinks is an error with this model.
        #expect(request["thinking"] == nil)
        #expect(request["messages"] as? [[String: String]] == [["role": "user", "content": facts]])
        #expect(!body.contains("secret-key"))
    }

    @Test
    func readsTheTextAndWhatItCost() throws {
        let answer = answer(#"{"text":"Eggs turned up on four days."}"#)
        #expect(try ClaudeSummaryWriter.text(in: answer) == "Eggs turned up on four days.")
        // A little more than a cent.
        #expect(answer.cost(at: .sonnet) == 11_000)
    }

    @Test
    func anAnswerOfNoUse() {
        #expect(throws: ReadingError.stoppedEarly(reason: "max_tokens")) {
            try ClaudeSummaryWriter.text(in: answer("", stopReason: "max_tokens"))
        }
        #expect(throws: ReadingError.wrongShape) {
            try ClaudeSummaryWriter.text(in: answer("Eggs turned up on four days."))
        }
        #expect(throws: ReadingError.refusedRequest(status: 502, message: "no message")) {
            try ClaudeSummaryWriter.text(in: ClaudeAnswer(status: 502, body: Data("<html>".utf8)))
        }
    }

    @Test
    func claudeKnowsItsWords() {
        #expect(summaryPrompt.contains("a, across, also, among"))
        // Each of these would judge, compare, or say how much.
        for word in ["only", "just", "often", "more", "less", "than", "too", "enough", "well", "over", "under", "good", "last"] {
            #expect(!summaryWords.contains(word), "\(word)")
        }
    }
}
