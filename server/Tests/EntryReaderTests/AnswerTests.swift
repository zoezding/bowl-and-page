import Foundation
import Testing

@testable import EntryReader

@Suite
struct AnswerTests {
    let reading = #"""
        {"safety":"none","situation":"log","question":"none","in_english":true,
        "health_notes":[],"about_section":"none",
        "meals":[{"dish":"toast","dish_is_plural":false,
        "time":{"day":"not_said","clock":"8:00","half":"not_said","part":"not_said"},
        "foods":[{"words":"Toast","food":"bread"}]}],
        "feelings":[{"words":"starving","kind":"hungry","meal":1,
        "time":{"day":"not_said","clock":"10:00","half":"not_said","part":"not_said"}}],
        "claims":[]}
        """#

    private func body(text: String, stopReason: String = "end_turn") -> Data {
        Data(
            """
            {"content":[{"type":"text","text":\(quoted(text))}],"stop_reason":"\(stopReason)",
            "usage":{"input_tokens":4000,"output_tokens":120}}
            """.utf8)
    }

    @Test
    func readsAnAnswer() throws {
        let measured = try MeasuredReading(status: 200, body: body(text: reading), time: .seconds(1))
        #expect(measured.reading.meals.first?.foods == [.init(words: "Toast", food: "bread")])
        #expect(measured.reading.feelings.first?.kind == .hungry)
        #expect(measured.tokensIn == 4000)
        #expect(measured.tokensFromCache == 0)
        #expect(measured.tokensOut == 120)
    }

    @Test
    func countsTheTokensAroundTheCacheToo() throws {
        let cached = String(decoding: body(text: reading), as: UTF8.self).replacing(
            #""input_tokens":4000"#,
            with: #""input_tokens":20,"cache_creation_input_tokens":80,"cache_read_input_tokens":3900"#)
        let measured = try MeasuredReading(status: 200, body: Data(cached.utf8), time: .zero)
        #expect(measured.tokensIn == 4000)
        #expect(measured.tokensFromCache == 3900)
    }

    /// In millionths of a US dollar. 9,900 tokens that Claude remembers and 160 back are US$0.0002, and to
    /// make it remember them is US$0.002.
    @Test(arguments: [
        (4000, 0, 0, 120, 460), (40, 0, 9900, 160, 183), (40, 9900, 0, 160, 2064), (0, 0, 0, 0, 0),
    ])
    func knowsWhatAnAnswerCosts(new: Int, remembered: Int, read: Int, out: Int, cost: Int) {
        // It costs the same when Claude stops in the middle.
        let body = """
            {"content":[],"stop_reason":"max_tokens","usage":{"input_tokens":\(new),"output_tokens":\(out),
            "cache_creation_input_tokens":\(remembered),"cache_read_input_tokens":\(read)}}
            """
        #expect(ClaudeAnswer(status: 200, body: Data(body.utf8)).cost(at: .haiku) == cost)
    }

    @Test
    func aRefusalIsFree() {
        let busy = Data(#"{"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}"#.utf8)
        #expect(ClaudeAnswer(status: 529, body: busy).cost(at: .haiku) == nil)
        #expect(ClaudeAnswer(status: 502, body: Data("<html>".utf8)).cost(at: .haiku) == nil)
    }

    @Test
    func readsWhatTheyAskAndWhetherItIsEnglish() throws {
        let asked = reading.replacing(
            #""question":"none","in_english":true"#, with: #""question":"with_medicine","in_english":false"#)
        let answer = try MeasuredReading(status: 200, body: body(text: asked), time: .zero).reading
        #expect(answer.question == .withMedicine)
        #expect(!answer.inEnglish)
    }

    @Test
    func readsWhetherAClaimIsAboutDieting() throws {
        let heard = reading.replacing(
            #""claims":[]"#,
            with: #""claims":[{"words":"toast is slimming","food":"bread","says_avoid":false,"about_dieting":true}]"#)
        let answer = try MeasuredReading(status: 200, body: body(text: heard), time: .zero).reading
        #expect(
            answer.claims
                == [.init(words: "toast is slimming", food: "bread", saysAvoid: false, aboutDieting: true)])
    }

    @Test(arguments: ["refusal", "max_tokens"])
    func aHalfAnswerIsNotRead(stopReason: String) {
        #expect(throws: ReadingError.stoppedEarly(reason: stopReason)) {
            try MeasuredReading(
                status: 200, body: body(text: reading, stopReason: stopReason), time: .zero)
        }
    }

    @Test
    func aWrongShapeSaysNothingAboutTheEntry() {
        #expect(throws: ReadingError.wrongShape) {
            try MeasuredReading(status: 200, body: body(text: #"{"safety":"Beef noodle soup"}"#), time: .zero)
        }
        #expect(!ReadingError.wrongShape.description.contains("Beef"))
    }

    @Test
    func onlyABusyServerIsWorthAnotherTry() throws {
        let busy = Data(#"{"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}"#.utf8)
        let error = #expect(throws: ReadingError.self) {
            try MeasuredReading(status: 529, body: busy, time: .zero)
        }
        #expect(error == .refusedRequest(status: 529, message: "Overloaded"))
        #expect(error?.isWorthRetrying == true)
        #expect(!ReadingError.refusedRequest(status: 400, message: "").isWorthRetrying)
        #expect(!ReadingError.stoppedEarly(reason: "refusal").isWorthRetrying)
    }

    /// A limit we set ourselves is a 400, and the one of the account a 429 with a code.
    @Test(arguments: [
        (400, "invalid_request_error", "null", true),
        (401, "authentication_error", "null", true),
        (429, "rate_limit_error", #"{"error_code":"enforced_spend_limit_reached"}"#, true),
        (429, "rate_limit_error", #"{"error_code":"schema_compilation_rate_limit_exceeded"}"#, false),
        (429, "rate_limit_error", "null", false),
        (529, "overloaded_error", "null", false),
    ])
    func knowsWhenOnlyWeCanChangeSomething(status: Int, type: String, details: String, isOurs: Bool) {
        let body = #"{"type":"error","error":{"type":"\#(type)","message":"No.","details":\#(details)}}"#
        let error = #expect(throws: ReadingError.self) {
            try MeasuredReading(status: status, body: Data(body.utf8), time: .zero)
        }
        #expect(error?.isOursToFix == isOurs)
    }

    @Test
    func findsTheWordsThatAreNotInTheEntry() throws {
        var reading = try MeasuredReading(status: 200, body: body(text: reading), time: .zero).reading
        #expect(reading.foodsWithWrongWords(in: "Toast at 8").isEmpty)
        #expect(reading.foodsWithWrongWords(in: "toast at 8").count == 1)

        // The same word twice points at two different places.
        reading.meals[0].foods = [.init(words: "egg", food: "egg"), .init(words: "egg", food: "egg")]
        #expect(reading.foodsWithWrongWords(in: "egg on egg").isEmpty)
        #expect(reading.foodsWithWrongWords(in: "one egg").count == 1)
    }
}
