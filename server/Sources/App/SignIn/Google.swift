import AsyncHTTPClient
import Crypto
import Foundation
import JWTKit

/// Who someone is at Google. We ask for nothing else.
struct GoogleAccount: Equatable, Sendable {
    /// It never changes. An email address can.
    var id: String
    var email: String?
}

/// Signing in with Google, as standard OpenID Connect. Its tokens are thrown away after use.
struct Google: Sendable {
    var clientID: String
    var clientSecret: String
    /// Where Google sends people back to. The project at Google has to list it, letter by letter.
    var wayBack: String
    var addresses = Addresses()
    /// After this, whoever signs in hears that Google isn't answering.
    var patience: Duration = .seconds(10)

    /// As in https://accounts.google.com/.well-known/openid-configuration. The tests have a Google of
    /// their own.
    struct Addresses: Sendable {
        var signIn = "https://accounts.google.com/o/oauth2/v2/auth"
        var tokens = "https://oauth2.googleapis.com/token"
        var keys = "https://www.googleapis.com/oauth2/v3/certs"
    }

    /// The address of the button "Continue with Google".
    func wayIn(_ secrets: SignInSecrets) -> String {
        addresses.signIn + "?"
            + form([
                "client_id": clientID,
                "redirect_uri": wayBack,
                "response_type": "code",
                "scope": "openid email",
                "state": secrets.state,
                "nonce": secrets.nonce,
                "code_challenge": secrets.challenge,
                "code_challenge_method": "S256",
            ])
    }

    /// Turns the code that Google sent along into the account it stands for.
    func account(for code: String, _ secrets: SignInSecrets) async throws -> GoogleAccount {
        let work = Task { () -> Result<GoogleAccount, GoogleProblem> in
            do {
                let token = try await token(for: code, secrets)
                return .success(try await account(in: token, secrets))
            } catch {
                return .failure(error as? GoogleProblem ?? .noAnswer)
            }
        }
        guard let result = await answer(within: patience, from: work) else {
            work.cancel()
            throw GoogleProblem.noAnswer
        }
        return try result.get()
    }

    private func token(for code: String, _ secrets: SignInSecrets) async throws -> String {
        struct Answer: Decodable {
            var id_token: String
        }
        var request = HTTPClientRequest(url: addresses.tokens)
        request.method = .POST
        request.headers.add(name: "content-type", value: "application/x-www-form-urlencoded")
        request.body = .bytes(
            Array(
                form([
                    "grant_type": "authorization_code",
                    "code": code,
                    "code_verifier": secrets.verifier,
                    "client_id": clientID,
                    "client_secret": clientSecret,
                    "redirect_uri": wayBack,
                ]).utf8
            )
        )
        return try await ask(request, for: Answer.self).id_token
    }

    /// Reads the answer only after checking that Google signed it, that it's for us and for this
    /// sign-in, and that it hasn't run out.
    private func account(in token: String, _ secrets: SignInSecrets) async throws -> GoogleAccount {
        // Google changes its keys now and then. There are few sign-ins, so we ask each time.
        let keys = try await ask(HTTPClientRequest(url: addresses.keys), for: JWKS.self)
        // The errors of the library can quote the token, so they end here.
        guard let collection = try? await JWTKeyCollection().add(jwks: keys),
            let answer = try? await collection.verify(token, as: IdentityToken.self, expectedAudience: clientID),
            answer.nonce == secrets.nonce
        else {
            throw GoogleProblem.untrusted
        }
        return GoogleAccount(id: answer.subject.value, email: answer.email)
    }

    private func ask<Answer: Decodable>(_ request: HTTPClientRequest, for: Answer.Type) async throws -> Answer {
        let response = try await HTTPClient.shared.execute(request, deadline: .distantFuture)
        guard response.status == .ok else {
            throw GoogleProblem.refused(status: Int(response.status.code))
        }
        let body = try await response.body.collect(upTo: 1024 * 1024)
        return try JSONDecoder().decode(Answer.self, from: Data(body.readableBytesView))
    }
}

/// Why nobody could be signed in. This goes into the log, and never a code or a token.
enum GoogleProblem: Error, Equatable {
    /// It took too long, couldn't be reached, or said something else than usual.
    case noAnswer
    /// 400 is a code that was used before, or is no code at all. 401 is our own wrong secret.
    case refused(status: Int)
    case untrusted
}

/// The three secrets of one sign-in. The browser keeps them in a cookie until it comes back.
struct SignInSecrets: Equatable, Sendable {
    /// Google sends it back in the address. So nobody can hand someone the end of another sign-in.
    let state: String
    /// Google signs it into its answer. So an old answer is worth nothing.
    let nonce: String
    /// Google only knows its hash until the end. So a code is worth nothing without this browser.
    let verifier: String

    init() {
        (state, nonce, verifier) = (randomSecret(), randomSecret(), randomSecret())
    }

    /// Nil when it can't be one of ours.
    init?(_ text: String) {
        let parts = text.split(separator: ".").map(String.init)
        guard parts.count == 3, parts.allSatisfy(isRandomSecret) else { return nil }
        (state, nonce, verifier) = (parts[0], parts[1], parts[2])
    }

    var text: String { [state, nonce, verifier].joined(separator: ".") }

    /// The hash of `verifier`, written the way PKCE wants it.
    var challenge: String {
        Data(SHA256.hash(data: Data(verifier.utf8))).base64EncodedString()
            .replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    }
}

/// What we read of Google's answer.
private struct IdentityToken: JWTIdentityToken {
    enum CodingKeys: String, CodingKey {
        case issuer = "iss"
        case subject = "sub"
        case audience = "aud"
        case expires = "exp"
        case nonce, email
    }

    var issuer: IssuerClaim
    var subject: SubjectClaim
    var audience: AudienceClaim
    var expires: ExpirationClaim
    var nonce: String?
    var email: String?

    func verify(using _: some JWTAlgorithm) throws {
        guard ["https://accounts.google.com", "accounts.google.com"].contains(issuer.value) else {
            throw JWTError.claimVerificationFailure(failedClaim: issuer, reason: "not from Google")
        }
        try expires.verifyNotExpired()
    }
}

/// The way a form is sent. `URLComponents` would leave a "+" alone, which then means a space.
private func form(_ fields: KeyValuePairs<String, String>) -> String {
    let harmless = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
    return fields.map { name, value in
        "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: harmless) ?? "")"
    }.joined(separator: "&")
}
