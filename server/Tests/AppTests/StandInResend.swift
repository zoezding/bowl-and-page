import Foundation
import Hummingbird
import HummingbirdTesting
import Synchronization
import Testing

@testable import App

/// Takes the place of Resend, on this computer. It refuses what https://resend.com/docs says the real one refuses.
final class StandInResend: Sendable {
    /// An email that arrived.
    struct Mail: Decodable, Equatable {
        var from: String
        var to: String
        var subject: String
        var text: String
        var headers: [String: String]
    }

    enum Trouble {
        case refuses(status: Int, name: String)
        /// The email arrives, but the answer takes longer than we wait.
        case answersLate
    }

    private struct State {
        var mails: [Mail] = []
        var tries = 0
        var trouble: Trouble?
        /// Everything that came, by its key.
        var known: [String: String] = [:]
    }

    static let key = "re_made-up"
    private let state: Mutex<State>

    init(_ trouble: Trouble? = nil) {
        state = Mutex(State(trouble: trouble))
    }

    var mails: [Mail] { state.withLock { $0.mails } }
    var tries: Int { state.withLock { $0.tries } }
    /// As they came, in JSON.
    var bodies: [String] { state.withLock { Array($0.known.values) } }

    func recover() { state.withLock { $0.trouble = nil } }

    func run(_ test: @Sendable (Resend) async throws -> Void) async throws {
        try await Application(router: router()).test(.live) { client in
            var resend = Resend(key: Self.key, address: "http://localhost:\(try #require(client.port))")
            if case .answersLate? = state.withLock({ $0.trouble }) { resend.patience = .seconds(1) }
            try await test(resend)
        }
    }

    private func router() -> Router<BasicRequestContext> {
        let router = Router()
        router.post("/emails") { request, _ -> Response in
            guard request.headers[.userAgent] != nil else { return self.refusal(403, "") }
            guard request.headers[.authorization] == "Bearer \(Self.key)" else {
                return self.refusal(401, "validation_error")
            }
            #expect(request.headers[.contentType] == "application/json")
            let key = try #require(request.headers[.init("Idempotency-Key")!])
            #expect((1...256).contains(key.count))
            let body = String(buffer: try await request.body.collect(upTo: 1024 * 1024))
            let mail = try JSONDecoder().decode(Mail.self, from: Data(body.utf8))
            let refusal = self.state.withLock { state -> (Int, String)? in
                state.tries += 1
                if case .refuses(let status, let name)? = state.trouble { return (status, name) }
                if let before = state.known[key] {
                    return before == body ? nil : (409, "invalid_idempotent_request")
                }
                state.known[key] = body
                state.mails.append(mail)
                return nil
            }
            if let (status, name) = refusal { return self.refusal(status, name) }
            if case .answersLate? = self.state.withLock({ $0.trouble }) { try await Task.sleep(for: .seconds(1.2)) }
            return Response(status: .ok, body: .init(byteBuffer: ByteBuffer(string: #"{"id": "49a3999c"}"#)))
        }
        return router
    }

    /// Its message can quote what we sent.
    private func refusal(_ status: Int, _ name: String) -> Response {
        let body = #"{"statusCode": \#(status), "name": "\#(name)", "message": "Not to ming@example.com"}"#
        return Response(status: .init(code: status), body: .init(byteBuffer: ByteBuffer(string: body)))
    }
}
