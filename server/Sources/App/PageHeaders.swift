import Hummingbird

/// Tells the browser what a page of ours may do, and how long to keep each file.
struct PageHeaders<Context: RequestContext>: RouterMiddleware {
    /// Whether search engines may show our pages. Zoe decides when.
    let isListed: Bool

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        var response = try await next(request, context)

        // Everything the page loads comes from our own address.
        response.headers[.contentSecurityPolicy] =
            "default-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'; object-src 'none'"
        response.headers[.xContentTypeOptions] = "nosniff"
        response.headers[.init("Referrer-Policy")!] = "same-origin"

        // `web/public/robots.txt` still lets them read, or they would never see this.
        if !isListed {
            response.headers[.init("X-Robots-Tag")!] = "noindex"
        }

        // An answer that is only for one browser has said so already.
        if response.headers[.cacheControl] == nil {
            // Vite puts a fingerprint in the names under /assets, so those files never change.
            // Everything else, such as index.html, is checked for a new version each time.
            let isFingerprinted = request.uri.path.hasPrefix("/assets/")
            response.headers[.cacheControl] =
                isFingerprinted ? "public, max-age=31536000, immutable" : "no-cache"
        }
        return response
    }
}
