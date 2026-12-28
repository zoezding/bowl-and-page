import AsyncHTTPClient
import Foundation

/// The service that sends our emails.
struct Resend: Sendable {
    let key: String
    /// Tests have one of their own.
    var address = "https://api.resend.com"
    var patience: Duration = .seconds(10)

    /// - Parameter once: for 24 hours, the same email with the same one arrives only once, however often we send it.
    func send(_ email: Email, once: String) async throws {
        var request = HTTPClientRequest(url: "\(address)/emails")
        request.method = .POST
        request.headers.add(name: "authorization", value: "Bearer \(key)")
        request.headers.add(name: "content-type", value: "application/json")
        request.headers.add(name: "idempotency-key", value: once)
        // It refuses a request that doesn't say what sent it.
        request.headers.add(name: "user-agent", value: "AsyncHTTPClient")
        let encoder = JSONEncoder()
        // In the same order each time, or a second try would look like another email.
        encoder.outputFormatting = .sortedKeys
        request.body = .bytes(try encoder.encode(email))
        let response = try await HTTPClient.shared.execute(request, timeout: .init(patience))
        let answer = try await response.body.collect(upTo: 1024 * 1024)
        guard response.status == .ok else {
            struct Refusal: Decodable { var name: String }
            let refusal = try? JSONDecoder().decode(Refusal.self, from: Data(answer.readableBytesView))
            throw ResendProblem.refused(status: Int(response.status.code), name: refusal?.name)
        }
    }
}

/// What https://resend.com/docs/api-reference/emails/send-email takes. It only has text, so nothing in it can tell
/// anyone whether it was opened.
struct Email: Encodable, Equatable, Sendable {
    /// An answer goes there too, and reaches Zoe.
    var from = "Bowl & Page <privacy@bowlandpage.com>"
    var to: String
    var subject: String
    var text: String
    var headers: [String: String] = [:]
}

enum ResendProblem: Error, Equatable {
    /// The name is one of https://resend.com/docs/api-reference/errors, such as "daily_quota_exceeded".
    case refused(status: Int, name: String?)

    /// Whether the same email could still go out later. It couldn't when something in it is wrong. It could when
    /// Resend is busy or doesn't answer, when the key or the domain is wrong, and when today's emails are used up.
    static func canPass(_ error: any Error) -> Bool {
        guard case .refused(let status, _)? = error as? ResendProblem else { return true }
        return status >= 500 || [401, 403, 429].contains(status)
    }

    /// Whether it stays like this until Zoe does something.
    static func isOursToFix(_ error: any Error) -> Bool {
        guard case .refused(let status, let name)? = error as? ResendProblem else { return false }
        return status < 500 && name != "rate_limit_exceeded"
    }

    /// Only the kind of error. The rest of Resend's answer can have an address in it.
    static func reason(for error: any Error) -> String {
        guard case .refused(let status, let name)? = error as? ResendProblem else { return "\(type(of: error))" }
        let isPlain = name?.allSatisfy { $0 == "_" || ("a"..."z").contains($0) } ?? false
        return "Resend answered \(status)" + (isPlain ? ", \(name!)" : "")
    }
}
