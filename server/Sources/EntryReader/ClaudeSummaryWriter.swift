import AsyncHTTPClient
import Foundation

/// Words weeks with Claude, one request each. It's a better model than the one for entries, because this one writes
/// something that people read. It thinks before it writes, and that can't be turned off.
public struct ClaudeSummaryWriter: SummaryWriter {
    private let apiKey: String
    private let model: String
    private let http: HTTPClient

    public init(apiKey: String, model: String = "claude-sonnet-5-6", http: HTTPClient = .shared) {
        self.apiKey = apiKey
        self.model = model
        self.http = http
    }

    public func write(about facts: String, spent: @Sendable (Int) async -> Void) async throws -> String {
        let answer = try await askClaude(requestBody(for: facts), apiKey: apiKey, seconds: 60, http: http)
        if let microdollars = answer.cost(at: .sonnet) {
            await spent(microdollars)
        }
        return try Self.text(in: answer)
    }

    /// What it thought counts as part of the answer, so there is room for more than the text.
    func requestBody(for facts: String) -> String {
        """
        {"model":\(quoted(model)),"max_tokens":4000,\
        "output_config":{"format":{"type":"json_schema","schema":{"type":"object",\
        "properties":{"text":{"type":"string"}},"required":["text"],"additionalProperties":false}}},\
        "system":\(quoted(summaryPrompt)),\
        "messages":[{"role":"user","content":\(quoted(facts))}]}
        """
    }

    static func text(in answer: ClaudeAnswer) throws -> String {
        struct Summary: Decodable {
            let text: String
        }
        do {
            return try JSONDecoder().decode(Summary.self, from: Data(try answer.opened().text.utf8)).text
        } catch is DecodingError {
            throw ReadingError.wrongShape
        }
    }
}
