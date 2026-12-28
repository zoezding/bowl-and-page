import Configuration
import CryptoExtras
import EntryReader
import Foundation
import Hummingbird
import HummingbirdTesting
import JWTKit
import Synchronization
import Testing

@testable import App

/// Takes the place of Google, on this computer. It is as strict as the real one, and signs what it says
/// with a key of its own.
final class StandInGoogle: Sendable {
    /// What it does differently, to see that we notice.
    enum Trick: CaseIterable {
        case otherNonce, noNonce, otherAudience, alsoForOthers, otherIssuer, expired, otherKey, unsigned
    }

    /// How it fails.
    enum Trouble {
        case down, noSense, refusesUs, slow
    }

    static let clientID = "bowl-and-page.test"
    static let clientSecret = "only for the tests"

    private struct Choice {
        var account: GoogleAccount
        var challenge: String
        var nonce: String
        var wayBack: String
    }

    private struct State {
        var choices: [String: Choice] = [:]
        var trick: Trick?
        var trouble: Trouble?
        var timesAsked = 0
        var tokens: [String] = []
    }

    private let state = Mutex(State())

    /// How often our server came with a code.
    var timesAsked: Int { state.withLock(\.timesAsked) }
    /// The tokens that it gave away.
    var tokens: [String] { state.withLock(\.tokens) }

    func play(_ trick: Trick) { state.withLock { $0.trick = trick } }
    func have(_ trouble: Trouble?) { state.withLock { $0.trouble = trouble } }

    /// How our server knows it.
    func asWeKnowIt(port: Int, patience: Duration = .seconds(30)) -> Google {
        Google(
            clientID: Self.clientID,
            clientSecret: Self.clientSecret,
            wayBack: "https://bowlandpage.test/auth/google/callback",
            addresses: .init(
                tokens: "http://localhost:\(port)/token",
                keys: "http://localhost:\(port)/certs"
            ),
            patience: patience
        )
    }

    // MARK: What people do there

    /// Someone picks an account at `address`, where our server sent them. Answers with the way back.
    func choose(_ account: GoogleAccount, at address: String) throws -> String {
        let asked = try Self.fields(of: address)
        #expect(asked["response_type"] == "code")
        #expect(asked["code_challenge_method"] == "S256")
        #expect(asked["client_id"] == Self.clientID)
        // The real ones have a slash in them.
        let code = "4/0A_\(UUID().uuidString)"
        let choice = Choice(
            account: account,
            challenge: try #require(asked["code_challenge"]),
            nonce: try #require(asked["nonce"]),
            wayBack: try #require(asked["redirect_uri"])
        )
        state.withLock { $0.choices[code] = choice }
        return try wayBack(asked, "code=\(code.replacing("/", with: "%2F"))&scope=email%20openid&prompt=none")
    }

    func cancel(at address: String) throws -> String {
        try wayBack(Self.fields(of: address), "error=access_denied")
    }

    private func wayBack(_ asked: [String: String], _ answer: String) throws -> String {
        let address = try #require(asked["redirect_uri"])
        let page = try #require(URLComponents(string: address)).path
        return "\(page)?state=\(try #require(asked["state"]))&\(answer)"
    }

    static func fields(of address: String) throws -> [String: String] {
        let items = try #require(URLComponents(string: address)?.queryItems)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    // MARK: What our server asks it

    func router() -> Router<BasicRequestContext> {
        let router = Router()
        router.post("/token") { request, _ in
            let body = try await request.body.collect(upTo: 10_000)
            return try await self.token(for: Self.fields(of: "/?" + String(buffer: body)))
        }
        router.get("/certs") { _, _ in
            try Self.json(["keys": [Self.publicKey]])
        }
        return router
    }

    private func token(for asked: [String: String]) async throws -> Response {
        let (choice, trick, trouble) = state.withLock { state in
            state.timesAsked += 1
            // A code works once.
            let choice = asked["code"].flatMap { state.choices.removeValue(forKey: $0) }
            return (choice, state.trick, state.trouble)
        }
        switch trouble {
        case .down: throw HTTPError(.serviceUnavailable)
        case .noSense: return Response(status: .ok, body: .init(byteBuffer: ByteBuffer(string: "<html>")))
        case .refusesUs: throw HTTPError(.unauthorized)
        case .slow: try await Task.sleep(for: .seconds(1))
        case nil: break
        }
        guard let choice, asked["grant_type"] == "authorization_code", asked["redirect_uri"] == choice.wayBack,
            asked["client_id"] == Self.clientID, asked["client_secret"] == Self.clientSecret,
            Self.hash(of: asked["code_verifier"] ?? "") == choice.challenge
        else {
            throw HTTPError(.badRequest)
        }
        let token = try await Self.sign(choice.account, nonce: choice.nonce, trick)
        state.withLock { $0.tokens.append(token) }
        return try Self.json(["id_token": token, "access_token": "not for us", "token_type": "Bearer"])
    }

    private static func sign(_ account: GoogleAccount, nonce: String, _ trick: Trick?) async throws -> String {
        let now = Date.now.timeIntervalSince1970
        var claims = Claims(
            iss: trick == .otherIssuer ? "https://accounts.example" : "https://accounts.google.com",
            sub: account.id,
            aud: trick == .otherAudience ? ["someone-else.test"] : [clientID],
            exp: Int(trick == .expired ? now - 60 : now + 3600),
            nonce: trick == .otherNonce ? "of another sign-in" : nonce,
            email: account.email
        )
        if trick == .noNonce { claims.nonce = nil }
        if trick == .alsoForOthers { claims.aud.append("someone-else.test") }
        let keys = JWTKeyCollection()
        await keys.add(rsa: trick == .otherKey ? wrongKey : key, digestAlgorithm: .sha256, kid: "one")
        let token = try await keys.sign(claims, kid: "one")
        guard trick == .unsigned else { return token }
        let head = Data(#"{"alg":"none","typ":"JWT"}"#.utf8).inAddress
        return "\(head).\(token.split(separator: ".")[1])."
    }

    private struct Claims: JWTPayload {
        var iss: String
        var sub: String
        var aud: [String]
        var exp: Int
        var nonce: String?
        var email: String?

        func verify(using _: some JWTAlgorithm) {}
    }

    private static let key = newKey()
    private static let wrongKey = newKey()

    private static func newKey() -> JWTKit.Insecure.RSA.PrivateKey {
        try! .init(backing: .init(keySize: .bits2048))
    }

    private static var publicKey: [String: String] {
        get throws {
            let numbers = try key.publicKey.getKeyPrimitives()
            return [
                "kty": "RSA", "alg": "RS256", "use": "sig", "kid": "one",
                "n": numbers.modulus.inAddress, "e": numbers.publicExponent.inAddress,
            ]
        }
    }

    private static func hash(of verifier: String) -> String {
        Data(SHA256.hash(data: Data(verifier.utf8))).inAddress
    }

    private static func json(_ body: some Encodable) throws -> Response {
        Response(
            status: .ok, headers: [.contentType: "application/json"],
            body: .init(byteBuffer: ByteBuffer(bytes: try JSONEncoder().encode(body)))
        )
    }
}

extension Data {
    /// base64 as it is written in addresses and tokens.
    fileprivate var inAddress: String {
        base64EncodedString().replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    }
}

/// The whole server, with an empty database and a Google that takes the place of the real one.
func withGoogle(
    patience: Duration = .seconds(30), reader: any EntryReader = StandIn(), bot: TestBot? = nil,
    friendsBot: TelegramBot? = nil, resend: Resend? = nil, isOpen: Bool = false,
    _ test: @Sendable (any TestClientProtocol, ConfigReader, StandInGoogle) async throws -> Void
) async throws {
    let google = StandInGoogle()
    try await Application(router: google.router()).test(.live) { live in
        let port = try #require(live.port)
        let ours = google.asWeKnowIt(port: port, patience: patience)
        try await withSite(
            reader: reader, google: ours, bot: bot, friendsBot: friendsBot, resend: resend, isOpen: isOpen
        ) { client, config in
            try await test(client, config, google)
        }
    }
}
