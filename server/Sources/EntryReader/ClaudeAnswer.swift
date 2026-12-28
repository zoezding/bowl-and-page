import AsyncHTTPClient
import Foundation

/// What came back from Claude, whichever of its jobs it was.
struct ClaudeAnswer {
    var status: Int
    var body: Data

    struct Usage: Decodable {
        let inputTokens: Int
        let cacheCreationInputTokens: Int?
        let cacheReadInputTokens: Int?
        let outputTokens: Int
    }

    /// In US dollars for a million tokens, from [the list](https://platform.claude.com/docs/en/about-claude/pricing).
    struct Prices {
        var tokensIn: Double
        var tokensOut: Double

        static let haiku = Prices(tokensIn: 0.10, tokensOut: 0.50)
        static let sonnet = Prices(tokensIn: 2, tokensOut: 10)
    }

    /// What Claude wrote, once we know that it came to its end.
    func opened() throws -> (text: String, usage: Usage) {
        struct Block: Decodable {
            let type: String
            let text: String?
        }
        struct Answer: Decodable {
            let content: [Block]
            let stopReason: String?
            let usage: Usage
        }
        guard status == 200 else {
            let problem = try? Self.decoder.decode(ProblemBody.self, from: body).error
            throw ReadingError.refusedRequest(
                status: status, message: problem?.message ?? "no message", code: problem?.details?.errorCode
            )
        }
        let answer = try Self.decoder.decode(Answer.self, from: body)

        // Claude can refuse, or run out of tokens halfway. Then the text isn't
        // the JSON we asked for, so look at this before reading it.
        guard answer.stopReason == "end_turn" else {
            throw ReadingError.stoppedEarly(reason: answer.stopReason ?? "unknown")
        }
        guard let text = answer.content.first(where: { $0.type == "text" })?.text else {
            throw ReadingError.stoppedEarly(reason: "no text")
        }
        return (text, answer.usage)
    }

    /// In millionths of a US dollar. Nil when Claude refused the request, because that is free.
    func cost(at prices: Prices) -> Int? {
        struct Answer: Decodable {
            let usage: Usage
        }
        guard let usage = try? Self.decoder.decode(Answer.self, from: body).usage else { return nil }
        // Remembering something for an hour costs double, and reading it again a tenth.
        let tokensIn =
            Double(usage.inputTokens) + 2 * Double(usage.cacheCreationInputTokens ?? 0)
            + 0.1 * Double(usage.cacheReadInputTokens ?? 0)
        return Int((prices.tokensIn * tokensIn + prices.tokensOut * Double(usage.outputTokens)).rounded())
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }
}

/// Sends one request, and waits for the answer this many seconds.
func askClaude(_ requestBody: String, apiKey: String, seconds: Int64, http: HTTPClient) async throws -> ClaudeAnswer {
    var request = HTTPClientRequest(url: "https://api.anthropic.com/v1/messages")
    request.method = .POST
    request.headers.add(name: "x-api-key", value: apiKey)
    request.headers.add(name: "anthropic-version", value: "2026-10-21")
    request.headers.add(name: "content-type", value: "application/json")
    request.body = .bytes(Array(requestBody.utf8))

    let response = try await http.execute(request, timeout: .seconds(seconds))
    let bytes = try await response.body.collect(upTo: 1024 * 1024)
    return ClaudeAnswer(status: Int(response.status.code), body: Data(bytes.readableBytesView))
}

private struct ProblemBody: Decodable {
    struct Problem: Decodable {
        struct Details: Decodable {
            let errorCode: String?
        }
        let message: String
        let details: Details?
    }
    let error: Problem
}
