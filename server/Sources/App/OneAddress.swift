import Hummingbird

/// Sends whoever opens the site under `www.` on to the same page without it. A browser keeps the cookies
/// of the two apart, so nobody could sign in there: Google sends everyone back to our one address.
struct OneAddress<Context: RequestContext>: RouterMiddleware {
    var siteAddress: String

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        if let right = rightAddress(of: request.head.authority, request.uri.string, siteAddress: siteAddress) {
            return .redirect(to: right, type: .permanent)
        }
        return try await next(request, context)
    }
}

/// Nil when the request came to the right address, or to one we don't know, such as the one App Platform
/// asks for `/health`.
func rightAddress(of host: String?, _ page: String, siteAddress: String) -> String? {
    guard let host, let start = siteAddress.range(of: "://"), page.hasPrefix("/"),
        host.lowercased() == "www." + siteAddress[start.upperBound...]
    else {
        return nil
    }
    return siteAddress + page
}
