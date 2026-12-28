import Hummingbird

/// Every page is the same file, and the browser sees from the address which one to show.
/// So an address we don't know gets `index.html`, and reloading `/settings` works. Only the words
/// that are in it for search engines differ, see `ReadyMadePages`.
func addPages(
    to router: Router<AppRequestContext>, pages: ReadyMadePages, siteAddress: String, pageFolder: String
) {
    @Sendable func send(_ request: Request, _ context: AppRequestContext) throws -> Response {
        guard isPage(request.uri.path) else {
            throw HTTPError(.notFound)
        }
        let page = pages.page(at: request.uri.path)
        return Response(
            status: .ok,
            headers: [
                .contentType: "text/html; charset=utf-8",
                // The page a search engine should list. In the HTML it would stay the same when someone turns to
                // another page, and Safari and Chrome on a phone share that address and not the one they show.
                .init("Link")!: "<\(siteAddress)\(page.address ?? "/")>; rel=\"canonical\"",
            ],
            body: .init(byteBuffer: ByteBuffer(string: try page.html(from: pageFolder, siteAddress: siteAddress)))
        )
    }
    router.get("/", use: send)
    // Any other route goes before this one, whichever is added first.
    router.get("**", use: send)
    // The button on this page asks the same address with POST, and that route would hide the page.
    router.get("/emails/stop/{key}", use: send)

    // `web/public/robots.txt` leads to it.
    router.get("/sitemap.xml") { _, _ in
        Response(
            status: .ok,
            headers: [.contentType: "application/xml; charset=utf-8"],
            body: .init(byteBuffer: ByteBuffer(string: pages.sitemap(siteAddress: siteAddress)))
        )
    }
}

/// Nothing under `/api` is a page, and neither is a file, which has a dot in its name.
/// A page in place of a script that is gone would break the site, and the browser would keep
/// it for a year.
private func isPage(_ path: String) -> Bool {
    let first = path.split(separator: "/").first
    return first != "api" && first != "assets" && !path.contains(".")
}
