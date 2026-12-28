import API
import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Logging
import OpenAPIRuntime
import Synchronization
import Testing

@testable import App

/// What someone wrote never comes back in an error, and never reaches the log. These run
/// with the log as detailed as it gets, and over a real connection, because that is where
/// Hummingbird writes down errors that nobody caught.
@Suite
struct PrivacyTests {
    private let sentence = "zebra soup under a purple moon"

    @Test
    func aRequestInTheWrongShapeStaysPrivate() async throws {
        let log = Log()
        let app = Application(
            router: try buildRouter(handlers: .forTests()),
            logger: log.logger
        )
        try await app.test(.live) { client in
            // The words where a list should be or in one, and no JSON at all.
            let entry = #"{"id": "1", "words": "\#(sentence)", "start": "\#(sentence)"}"#
            let note = #"{"note": ["\#(sentence)"]}"#
            let wrong: [(HTTPRequest.Method, String, String)] = [
                (.post, "/api/entries", entry), (.post, "/api/entries", sentence),
                (.patch, "/api/margins/water", note), (.patch, "/api/margins/water", sentence),
            ]
            for (method, address, text) in wrong {
                let body = ByteBuffer(string: text)
                try await client.execute(uri: address, method: method, headers: fromOurPage, body: body) { response in
                    #expect(response.status == .badRequest)
                    #expect(!String(buffer: response.body).contains(sentence))
                }
            }
        }
        #expect(!log.text.contains(sentence))
        // The log itself works.
        #expect(log.text.contains("/api/entries"))
    }

    @Test
    func aFailureOfOurOwnStaysPrivate() async throws {
        let quiet = try await failing(with: [QuietErrors(), Failing()])
        #expect(quiet.status == .internalServerError)
        #expect(!quiet.answer.contains(sentence))
        #expect(!quiet.log.contains(sentence))
        #expect(quiet.log.contains("Failed to answer"))
        #expect(quiet.log.contains("writeEntry"))

        // Without our own piece the sentence is in the log, so this test would notice.
        let loud = try await failing(with: [Failing()])
        #expect(loud.log.contains(sentence))
    }

    @Test
    func aBodyThatIsTooLongIsRefused() async throws {
        let app = Application(router: try buildRouter(handlers: .forTests()))
        let body = ByteBuffer(repeating: UInt8(ascii: "a"), count: 2 * 1024 * 1024 + 1)
        try await app.test(.router) { client in
            let status = try await client.execute(uri: "/api/entries", method: .post, headers: fromOurPage, body: body) { $0.status }
            #expect(status == .contentTooLarge)
        }
    }

    /// Whoever has the code has the seat.
    @Test
    func theCodeOfAnInviteStaysOutOfTheLog() async throws {
        let code = InviteCode().text
        let log = Log()
        let app = Application(
            router: try buildRouter(
                handlers: .forTests(findInvite: { _ in Invite(name: "Ming") }),
                // Its index.html is the page before Vite builds it.
                pageFolder: repository.appending(path: "web").path()
            ),
            logger: log.logger
        )
        try await app.test(.live) { client in
            // The key in an email looks the same.
            for address in [
                "/invite/\(code)", "/invite/\(code)/", "/invite/\(code)/more", "/api/\(code)", "/emails/stop/\(code)",
            ] {
                try await client.execute(uri: address, method: .get) { _ in }
            }
            let cookie: HTTPFields = [.cookie: "invite=\(code)"]
            try await client.execute(uri: "/api/session", method: .get, headers: cookie) { response in
                #expect(String(buffer: response.body).contains("Ming"))
            }
        }
        #expect(!log.text.contains(code))
        // The log itself works.
        #expect(log.text.contains("/invite/{code}"))
        #expect(log.text.contains("/api/session"))
    }

    /// It only counts how many new people come from it.
    @Test
    func anInternetAddressStaysOutOfTheLog() async throws {
        let log = Log()
        let app = Application(router: try buildRouter(handlers: .forTests()), logger: log.logger)
        try await app.test(.live) { client in
            var headers = fromOurPage
            headers[.init("do-connecting-ip")!] = "203.0.113.77"
            let body = ByteBuffer(string: #"{"badge": "grain-foods", "choice": "tortilla"}"#)
            for _ in 1...21 {
                try await client.execute(uri: "/api/answers", method: .post, headers: headers, body: body) { response in
                    #expect(response.status == .ok)
                }
            }
        }
        #expect(!log.text.contains("203.0.113.77"))
        // The log itself works.
        #expect(log.text.contains("/api/answers"))
    }

    // MARK: Helpers

    private func failing(
        with middlewares: [any ServerMiddleware]
    ) async throws -> (status: HTTPResponse.Status, answer: String, log: String) {
        let log = Log()
        let router = Router()
        try Handlers.forTests().registerHandlers(on: router, middlewares: middlewares)
        let app = Application(router: router, logger: log.logger)
        let body = ByteBuffer(string: #"{"id": "\#(UUID())", "words": "\#(sentence)"}"#)
        let (status, answer) = try await app.test(.live) { client in
            try await client.execute(uri: "/api/entries", method: .post, headers: fromOurPage, body: body) { response in
                (response.status, String(buffer: response.body))
            }
        }
        return (status, answer, log.text)
    }
}

/// Fails the way our own code would: the generated code puts what came in into the error.
private struct Failing: ServerMiddleware {
    struct Failure: Error {}

    func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        metadata: ServerRequestMetadata,
        operationID: String,
        next: @Sendable (HTTPRequest, HTTPBody?, ServerRequestMetadata) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        let words = try await String(collecting: body ?? HTTPBody(), upTo: 1000)
        throw ServerError(
            operationID: operationID,
            request: request,
            requestBody: nil,
            requestMetadata: metadata,
            operationInput: words,
            causeDescription: "User handler threw an error.",
            underlyingError: Failure()
        )
    }
}

/// A log that remembers every line.
final class Log: Sendable {
    private let lines = Mutex<[String]>([])

    var text: String { lines.withLock { $0.joined(separator: "\n") } }

    var logger: Logger {
        var logger = Logger(label: "privacy-tests") { _ in Handler(keeper: self) }
        logger.logLevel = .trace
        return logger
    }

    private struct Handler: LogHandler {
        let keeper: Log
        var metadata: Logger.Metadata = [:]
        var logLevel: Logger.Level = .trace

        subscript(metadataKey key: String) -> Logger.Metadata.Value? {
            get { metadata[key] }
            set { metadata[key] = newValue }
        }

        func log(event: LogEvent) {
            let error = event.error.map { "\($0)" } ?? ""
            keeper.lines.withLock {
                $0.append("\(event.message) \(event.metadata ?? [:]) \(metadata) \(error)")
            }
        }
    }
}
