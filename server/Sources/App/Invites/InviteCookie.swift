import Hummingbird

/// Remembers for 30 days that this browser has an invite. Code in the page can't read it.
func inviteCookie(_ code: InviteCode, siteAddress: String) -> Cookie {
    Cookie(
        name: "invite",
        value: code.text,
        maxAge: 30 * 24 * 60 * 60,
        path: "/",
        // Safari wouldn't keep a secure cookie from http://localhost.
        secure: siteAddress.hasPrefix("https://"),
        httpOnly: true,
        sameSite: .lax
    )
}

/// Who is asking. The generated code only hands on what `openapi.yaml` describes, so this
/// goes past it.
enum Visitor {
    @TaskLocal static var invite: InviteCode?
}

/// Reads the cookie for the answers of the API. The page asks who this browser is on every visit,
/// and then the 30 days start again.
struct ReadInviteCookie: RouterMiddleware {
    typealias Context = AppRequestContext

    var siteAddress: String

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        let code = request.cookies["invite"].flatMap { InviteCode($0.value) }
        var response = try await Visitor.$invite.withValue(code) {
            try await next(request, context)
        }
        if let code, request.uri.path == "/api/session" {
            response.headers[.cacheControl] = "private, no-store"
            response.setCookie(inviteCookie(code, siteAddress: siteAddress))
        }
        return response
    }
}
