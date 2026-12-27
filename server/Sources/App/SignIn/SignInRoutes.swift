import Hummingbird
import Logging

/// Signing in and out. These answer with a way to another page, so they aren't in `openapi.yaml`.
///
/// Without a client ID there is no Google, and then nobody can sign in.
func addSignIn(
    to router: some RouterMethods<AppRequestContext>, google: Google?, diary: any Diary, siteAddress: String
) {
    // It is always there. Whoever is signed in can sign out, whatever happens to our project at Google.
    router.post("/auth/logout") { _, _ -> Response in
        var response = Response(status: .noContent)
        if let browser = Visitor.current.browser, try await diary.signOut(browser) {
            response.setCookie(closedCookie("session", "", maxAge: 0, siteAddress: siteAddress))
        }
        return response
    }

    guard let google else { return }

    router.get("/auth/google") { _, _ -> Response in
        let secrets = SignInSecrets()
        var response = Response.redirect(to: google.wayIn(secrets), type: .found)
        response.setCookie(secretsCookie(secrets.text, maxAge: 10 * 60, siteAddress: siteAddress))
        return response
    }

    router.get("/auth/google/callback") { request, context -> Response in
        let page: String
        do {
            page = try await finish(request, google: google, diary: diary)
        } catch {
            // Only the kind of problem. A code, a token or a row of the database must not end up here.
            let why = (error as? GoogleProblem).map { "\($0)" } ?? "\(type(of: error))"
            context.logger.error("Signing in failed", metadata: ["why": "\(why)"])
            let isGoogle = error is GoogleProblem && error as? GoogleProblem != .refused(status: 400)
            page = isGoogle ? "/sign-in?google=down" : await notSignedIn(diary)
        }
        var response = Response.redirect(to: page, type: .found)
        // They work once.
        response.setCookie(secretsCookie("", maxAge: 0, siteAddress: siteAddress))
        return response
    }
}

/// Signs someone in who comes back from Google, and says which page they see then. What comes after
/// `?google=` is known to `web/src/signIn/fromGoogle.ts` too.
private func finish(_ request: Request, google: Google, diary: any Diary) async throws -> String {
    let query = request.uri.queryParameters
    // Without them, the ten minutes are over, or this sign-in began somewhere else.
    guard let secrets = request.cookies["sign-in"].flatMap({ SignInSecrets($0.value) }),
        query["state"].map(String.init) == secrets.state
    else {
        return await notSignedIn(diary)
    }
    guard let code = query["code"].map(String.init) else {
        guard query["error"] == "access_denied" else { throw GoogleProblem.noAnswer }
        return await notSignedIn(diary)
    }
    let account = try await google.account(for: code, secrets)
    let visitor = Visitor.current
    switch try await diary.signIn(account, in: visitor.browser, with: visitor.invite, at: .now) {
    case .signedIn(let newBrowser, let entries):
        visitor.newBrowser.token = newBrowser
        return entries > 0 ? "/today?google=welcome&entries=\(entries)" : "/today"
    case .noInvite:
        // On trial, their seat went with an account that another phone deleted.
        return await hasDiary(diary) ? "/today?google=taken" : "/?google=no-invite"
    case .seatTaken:
        // Home says so by itself, because the invite of this browser is taken.
        return await hasDiary(diary) ? "/today?google=taken" : "/"
    }
}

/// Today with what they wrote, or the sign-in page.
private func notSignedIn(_ diary: any Diary) async -> String {
    await hasDiary(diary) ? "/today?google=cancelled" : "/sign-in?google=cancelled"
}

/// False as well when the database doesn't answer, so they always land on some page.
private func hasDiary(_ diary: any Diary) async -> Bool {
    guard let browser = Visitor.current.browser else { return false }
    return (try? await diary.owner(in: browser, at: .now)) ?? nil != nil
}

/// Only these two addresses get it.
private func secretsCookie(_ text: String, maxAge: Int, siteAddress: String) -> Cookie {
    closedCookie("sign-in", text, maxAge: maxAge, path: "/auth/google", siteAddress: siteAddress)
}
