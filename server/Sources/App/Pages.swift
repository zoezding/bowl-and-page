import Hummingbird

/// Every page is the same file, and the browser sees from the address which one to show.
/// So an address we don't know gets `index.html`, and reloading `/settings` works.
func addPages(to router: Router<AppRequestContext>, pageFolder: String) {
    let files = FileIO()
    // Any other route goes before this one, whichever is added first.
    router.get("**") { request, context -> Response in
        guard isPage(request.uri.path) else {
            throw HTTPError(.notFound)
        }
        return Response(
            status: .ok,
            headers: [.contentType: "text/html; charset=utf-8"],
            body: try await files.loadFile(path: "\(pageFolder)/index.html", context: context)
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
