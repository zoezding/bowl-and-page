import Hummingbird

/// Refuses a request that would change something, unless a page of ours sent it. So another site
/// can't write in a friend's diary while they look at it.
struct OwnPagesOnly<Context: RequestContext>: RouterMiddleware {
    var siteAddress: String

    func handle(
        _ request: Request,
        context: Context,
        next: (Request, Context) async throws -> Response
    ) async throws -> Response {
        guard request.method == .get || request.method == .head || isFromOurPage(request) else {
            throw HTTPError(.forbidden)
        }
        return try await next(request, context)
    }

    /// The browser fills in both of these, and code in a page can't change them. An older one only
    /// has the second.
    private func isFromOurPage(_ request: Request) -> Bool {
        if let from = request.headers[.init("Sec-Fetch-Site")!] {
            return from == "same-origin"
        }
        return request.headers[.origin] == siteAddress
    }
}
