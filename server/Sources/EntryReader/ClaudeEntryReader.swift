import AsyncHTTPClient
import Crypto
import Foundation

/// Reads entries with Claude, one request each.
public struct ClaudeEntryReader: EntryReader {
    /// Such as "claude-haiku-5-5 3f2a9c1e". The end changes by itself when the instructions,
    /// the foods or the shape of the answer do.
    public let version: String
    private let apiKey: String
    private let model: String
    private let http: HTTPClient
    /// The request without the entry. It is the same every time.
    private let requestStart: String

    public init(
        apiKey: String,
        model: String = "claude-haiku-5-5",
        foods: [KnownFood],
        sections: [String],
        http: HTTPClient = .shared
    ) {
        self.apiKey = apiKey
        self.model = model
        self.http = http

        // Written as text to keep the schema's fields in order. Claude remembers the
        // instructions for an hour after each entry, and then they cost a tenth.
        self.requestStart = """
            {"model":\(quoted(model)),"max_tokens":2000,"thinking":{"type":"disabled"},\
            "output_config":{"format":{"type":"json_schema","schema":\(answerShape(foods: foods, sections: sections))}},\
            "system":[{"type":"text","text":\(quoted(prompt(foods: foods))),\
            "cache_control":{"type":"ephemeral","ttl":"1h"}}],
            """
        let fingerprint = SHA256.hash(data: Data(requestStart.utf8)).prefix(4)
        self.version = "\(model) \(fingerprint.map { String(format: "%02x", $0) }.joined())"
    }

    /// Knows the foods and the sections of `content/`.
    public init(apiKey: String, model: String = "claude-haiku-5-5", content: URL) throws {
        struct Badge: Decodable {
            var id: String
            var kind: String
        }
        func load<Value: Decodable>(_ type: [Value].Type, from file: String) throws -> [Value] {
            try JSONDecoder().decode(type, from: Data(contentsOf: content.appending(path: file)))
        }
        self.init(
            apiKey: apiKey,
            model: model,
            foods: try load([KnownFood].self, from: "foods.json"),
            sections: try load([Badge].self, from: "badges/badges.json").filter { $0.kind == "knowledge" }.map(\.id)
        )
    }

    public func read(_ entry: String, spent: @Sendable (Int) async -> Void) async throws -> EntryReading {
        try await readAndMeasure(entry, spent: spent).reading
    }

    /// The same as `read`, and what it took.
    public func readAndMeasure(
        _ entry: String, spent: @Sendable (Int) async -> Void = { _ in }
    ) async throws -> MeasuredReading {
        var request = HTTPClientRequest(url: "https://api.anthropic.com/v1/messages")
        request.method = .POST
        request.headers.add(name: "x-api-key", value: apiKey)
        request.headers.add(name: "anthropic-version", value: "2026-10-21")
        request.headers.add(name: "content-type", value: "application/json")
        request.body = .bytes(Array(requestBody(for: entry).utf8))

        let start = ContinuousClock.now
        let response = try await http.execute(request, timeout: .seconds(30))
        let bytes = try await response.body.collect(upTo: 1024 * 1024)
        let time = ContinuousClock.now - start

        let body = Data(bytes.readableBytesView)
        if let microdollars = MeasuredReading.cost(of: body) {
            await spent(microdollars)
        }
        return try MeasuredReading(status: Int(response.status.code), body: body, time: time)
    }

    func requestBody(for entry: String) -> String {
        requestStart + #""messages":[{"role":"user","content":\#(quoted(entry))}]}"#
    }
}

public struct MeasuredReading: Sendable {
    public var reading: EntryReading
    /// Everything we sent, also what Claude remembered.
    public var tokensIn: Int
    /// The part of `tokensIn` that Claude remembered.
    public var tokensFromCache: Int
    public var tokensOut: Int
    public var time: Duration

    init(status: Int, body: Data, time: Duration) throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        guard status == 200 else {
            let problem = try? decoder.decode(ProblemBody.self, from: body).error
            throw ReadingError.refusedRequest(
                status: status, message: problem?.message ?? "no message", code: problem?.details?.errorCode
            )
        }
        let answer = try decoder.decode(AnswerBody.self, from: body)

        // Claude can refuse, or run out of tokens halfway. Then the text isn't
        // the JSON we asked for, so look at this before reading it.
        guard answer.stopReason == "end_turn" else {
            throw ReadingError.stoppedEarly(reason: answer.stopReason ?? "unknown")
        }
        guard let text = answer.content.first(where: { $0.type == "text" })?.text else {
            throw ReadingError.stoppedEarly(reason: "no text")
        }
        do {
            reading = try decoder.decode(EntryReading.self, from: Data(text.utf8))
        } catch {
            // The decoder's own message can quote the entry, so leave it out.
            throw ReadingError.wrongShape
        }
        // `inputTokens` leaves out what went into the cache or came from it.
        tokensFromCache = answer.usage.cacheReadInputTokens ?? 0
        tokensIn = answer.usage.inputTokens + (answer.usage.cacheCreationInputTokens ?? 0) + tokensFromCache
        tokensOut = answer.usage.outputTokens
        self.time = time
    }

    /// In millionths of a US dollar, with [the prices of Haiku 5.5](https://platform.claude.com/docs/en/about-claude/pricing).
    /// Nil when Claude refused the request, because that is free.
    static func cost(of body: Data) -> Int? {
        struct Answer: Decodable {
            let usage: AnswerBody.Usage
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let usage = try? decoder.decode(Answer.self, from: body).usage else { return nil }
        // Remembering something for an hour costs double, and reading it again a tenth.
        let tokensIn =
            Double(usage.inputTokens) + 2 * Double(usage.cacheCreationInputTokens ?? 0)
            + 0.1 * Double(usage.cacheReadInputTokens ?? 0)
        return Int((0.10 * tokensIn + 0.50 * Double(usage.outputTokens)).rounded())
    }
}

public enum ReadingError: Error, Equatable, CustomStringConvertible {
    /// The message helps while testing. The server should log only the status,
    /// because nothing promises that the message never quotes the entry.
    case refusedRequest(status: Int, message: String, code: String? = nil)
    case stoppedEarly(reason: String)
    case wrongShape

    /// Whether the same request could work a moment later.
    public var isWorthRetrying: Bool {
        guard case .refusedRequest(let status, _, _) = self else { return false }
        return status == 429 || status >= 500
    }

    /// Whether only we can change something: the money for the month is used up, the key doesn't
    /// work, or our request is broken. [To a limit we set ourselves, Claude answers 400 like to a
    /// broken request](https://platform.claude.com/docs/en/api/errors), and only its message tells
    /// them apart. The limit of the account is a 429 with a code.
    public var isOursToFix: Bool {
        guard case .refusedRequest(let status, _, let code) = self else { return false }
        return code == "enforced_spend_limit_reached" || ((400..<500).contains(status) && status != 429)
    }

    public var description: String {
        switch self {
        case .refusedRequest(let status, let message, _): "Claude answered \(status): \(message)"
        case .stoppedEarly(let reason): "Claude stopped early: \(reason)"
        case .wrongShape: "Claude's answer had the wrong shape"
        }
    }
}

private struct AnswerBody: Decodable {
    struct Block: Decodable {
        let type: String
        let text: String?
    }
    struct Usage: Decodable {
        let inputTokens: Int
        let cacheCreationInputTokens: Int?
        let cacheReadInputTokens: Int?
        let outputTokens: Int
    }
    let content: [Block]
    let stopReason: String?
    let usage: Usage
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
