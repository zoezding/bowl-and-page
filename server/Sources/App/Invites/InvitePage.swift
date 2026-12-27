import Foundation
import Hummingbird

/// Opens an invite link.
///
/// Chat apps open it first, to make their preview, and they don't run the code of a page. So the
/// name is already in the HTML, and opening a link doesn't use it up.
func addInvites(
    to router: Router<AppRequestContext>,
    find: @escaping FindInvite,
    siteAddress: String,
    pageFolder: String
) {
    router.get("/invite/{code}") { _, context -> Response in
        guard var page = try? String(contentsOfFile: "\(pageFolder)/index.html", encoding: .utf8) else {
            throw HTTPError(.notFound)
        }
        var response = Response(
            status: .ok,
            headers: [
                .contentType: "text/html; charset=utf-8",
                .cacheControl: "private, no-store",
                .init("X-Robots-Tag")!: "noindex",
            ]
        )
        // A wrong link is the page as everyone sees it, and leaves an invite this browser has alone.
        let code = context.parameters.get("code").flatMap { InviteCode($0) }
        if let code, let invite = try await find(code) {
            // Once the seat is taken, the link doesn't say whose it is.
            if !invite.isTaken {
                page = withPreview(of: invite, in: page, siteAddress: siteAddress)
            }
            response.setCookie(inviteCookie(code, siteAddress: siteAddress))
        }
        response.body = ResponseBody(byteBuffer: ByteBuffer(string: page))
        return response
    }
}

/// Writes the preview anew, between the two comments in `web/index.html`.
///
/// It has no address of its own in it. With the one of the home page, some apps would show that
/// page's preview.
func withPreview(of invite: Invite, in page: String, siteAddress: String) -> String {
    guard let start = page.range(of: "<!-- preview -->"),
        let end = page.range(of: "<!-- /preview -->", range: start.upperBound..<page.endIndex)
    else {
        return page
    }
    let preview = """

            <meta property="og:type" content="website" />
            <meta property="og:site_name" content="Bowl &amp; Page" />
            <meta property="og:title" content="\(escaped(invite.name)), Zoe saved you a seat" />
            <meta property="og:description" content="Every bowl has a page" />
            <meta property="og:image" content="\(siteAddress)/invite.jpg" />
            <meta property="og:image:width" content="1200" />
            <meta property="og:image:height" content="630" />
            <meta name="twitter:card" content="summary_large_image" />
            
        """
    return page.replacingCharacters(in: start.upperBound..<end.lowerBound, with: preview)
}

/// So a name can't become part of the page's code.
private func escaped(_ text: String) -> String {
    text
        .replacing("&", with: "&amp;")
        .replacing("<", with: "&lt;")
        .replacing(">", with: "&gt;")
        .replacing("\"", with: "&quot;")
}
