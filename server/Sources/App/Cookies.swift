import Hummingbird

/// Who is asking. The generated code only hands on what `openapi.yaml` describes, so this
/// goes past it.
enum Visitor {
    @TaskLocal static var invite: InviteCode?
    @TaskLocal static var browser: SessionToken?
}

/// Reads the two cookies for the answers of the API. The page asks who this browser is on every
/// visit, and then the 30 days of both start again.
struct ReadCookies: RouterMiddleware {
    typealias Context = AppRequestContext

    var siteAddress: String

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        let invite = request.cookies["invite"].flatMap { InviteCode($0.value) }
        let browser = request.cookies["session"].flatMap { SessionToken($0.value) }
        var response = try await Visitor.$invite.withValue(invite) {
            try await Visitor.$browser.withValue(browser) {
                try await next(request, context)
            }
        }
        // These are only for this one browser. The book is the same for everyone.
        if ["/api/session", "/api/days", "/api/entries"].contains(request.uri.path) {
            response.headers[.cacheControl] = "private, no-store"
        }
        if request.uri.path == "/api/session" {
            if let invite {
                response.setCookie(inviteCookie(invite, siteAddress: siteAddress))
            }
            if let browser {
                response.setCookie(sessionCookie(browser, siteAddress: siteAddress))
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
func sessionCookie(_ browser: SessionToken, siteAddress: String) -> Cookie {
    closedCookie("session", browser.text, siteAddress: siteAddress)
}

/// Code in the page can't read it, and no other site can use it to change something here.
private func closedCookie(_ name: String, _ value: String, siteAddress: String) -> Cookie {
    Cookie(
        name: name,
        value: value,
        maxAge: Int(SessionToken.secondsWithoutAVisit),
        path: "/",
        // Safari wouldn't keep a secure cookie from http://localhost.
        secure: siteAddress.hasPrefix("https://"),
        httpOnly: true,
        sameSite: .lax
    )
}
