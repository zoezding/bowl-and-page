import Hummingbird
import Synchronization

/// Who is asking. The generated code only hands on what `openapi.yaml` describes, so this
/// goes past it.
struct Visitor: Sendable {
    @TaskLocal static var current = Visitor()

    var invite: InviteCode?
    var browser: SessionToken?
    /// Where on the internet they are. Only `NewReaders` counts with it, and it never goes into the log or
    /// the database. App Platform puts it into this header:
    /// https://docs.digitalocean.com/support/where-can-i-find-the-client-ip-address-of-a-request-connecting-to-my-app/
    var address: String?
    /// Where an answer leaves the key to a diary it just opened, so that `ReadCookies` sends it along.
    /// The generated code can't: it changes the spaces and semicolons that a cookie needs.
    let newBrowser = NewBrowser()
}

final class NewBrowser: Sendable {
    private let kept = Mutex<SessionToken?>(nil)

    var token: SessionToken? {
        get { kept.withLock { $0 } }
        set { kept.withLock { $0 = newValue } }
    }
}

/// Reads the two cookies for the API and for signing in. The page asks who this browser is on every
/// visit, and then the 30 days of both start again.
struct ReadCookies: RouterMiddleware {
    typealias Context = AppRequestContext

    var siteAddress: String

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        let visitor = Visitor(
            invite: request.cookies["invite"].flatMap { InviteCode($0.value) },
            browser: request.cookies["session"].flatMap { SessionToken($0.value) },
            address: request.headers[.init("do-connecting-ip")!]
        )
        var response = try await Visitor.$current.withValue(visitor) {
            try await next(request, context)
        }
        // These are only for this one browser. The book is the same for everyone.
        let path = request.uri.path
        let areTheirs = [
            "/api/session", "/api/days", "/api/entries", "/api/answers", "/api/badges", "/api/settings", "/api/export",
            "/api/account",
        ].contains(path)
<<<<<<< HEAD
        if areTheirs || path.hasPrefix("/api/challenges") || path.hasPrefix("/auth/") {
=======
        // The days with a food are theirs too, but not the 36 foods.
        if areTheirs || ["/auth/", "/api/badges/", "/api/foods/"].contains(where: path.hasPrefix) {
>>>>>>> pr/main
            response.headers[.cacheControl] = "private, no-store"
        }
        if path == "/api/session" {
            if let invite = visitor.invite {
                response.setCookie(inviteCookie(invite, siteAddress: siteAddress))
            }
            if let browser = visitor.browser {
                response.setCookie(sessionCookie(browser, siteAddress: siteAddress))
            }
        }
        if let browser = visitor.newBrowser.token {
            response.setCookie(sessionCookie(browser, siteAddress: siteAddress))
        }
        if path == "/api/account", response.status == .noContent {
            // The account and the invite are gone, so there is nothing left to remember.
            for name in ["invite", "session"] {
                response.setCookie(closedCookie(name, "", maxAge: 0, siteAddress: siteAddress))
            }
        }
        return response
    }
}

/// Remembers for 30 days that this browser has an invite.
func inviteCookie(_ code: InviteCode, siteAddress: String) -> Cookie {
    closedCookie("invite", code.text, siteAddress: siteAddress)
}

/// Remembers for 30 days that this browser can open a diary.
private func sessionCookie(_ browser: SessionToken, siteAddress: String) -> Cookie {
    closedCookie("session", browser.text, siteAddress: siteAddress)
}

/// Code in the page can't read it, and no other site can use it to change something here. A browser
/// throws it away after `maxAge` seconds.
func closedCookie(
    _ name: String, _ value: String, maxAge: Int = Int(SessionToken.secondsWithoutAVisit), path: String = "/",
    siteAddress: String
) -> Cookie {
    Cookie(
        name: name,
        value: value,
        maxAge: maxAge,
        path: path,
        // Safari wouldn't keep a secure cookie from http://localhost.
        secure: siteAddress.hasPrefix("https://"),
        httpOnly: true,
        sameSite: .lax
    )
}
