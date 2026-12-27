import AsyncHTTPClient
import Foundation

/// One of our two bots, as Telegram knows it.
struct TelegramBot: Sendable {
    let token: String
    /// Tests have one of their own.
    var address = "https://api.telegram.org"
    var patience: Duration = .seconds(10)

    /// Uses one of the methods on https://core.telegram.org/bots/api and gives back its answer. An error
    /// goes into the log only as `reason(for:)`: the address has the token in it.
    @discardableResult
    func ask(_ method: String, _ fields: some Encodable) async throws -> Data {
        var request = HTTPClientRequest(url: "\(address)/bot\(token)/\(method)")
        request.method = .POST
        request.headers.add(name: "content-type", value: "application/json")
        request.body = .bytes(try JSONEncoder().encode(fields))
        let response = try await HTTPClient.shared.execute(request, timeout: .init(patience))
        guard response.status == .ok else {
            throw TelegramProblem.refused(status: Int(response.status.code))
        }
        return Data(try await response.body.collect(upTo: 1024 * 1024).readableBytesView)
    }
}

enum TelegramProblem: Error {
    /// 401 and 404 are a wrong token. 400 is a wrong chat, or a webhook without HTTPS. 403 is a chat that
    /// Zoe hasn't started.
    case refused(status: Int)

    /// Only the kind of error.
    static func reason(for error: any Error) -> String {
        (error as? TelegramProblem).map { "\($0)" } ?? "\(type(of: error))"
    }
}
