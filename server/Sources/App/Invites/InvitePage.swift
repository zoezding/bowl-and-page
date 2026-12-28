import Hummingbird

/// Opens an invite link.
///
/// Chat apps open it first, to make their preview, and they don't run the code of a page. So the
/// name is already in the HTML, and opening a link doesn't use it up.
func addInvites(
    to router: Router<AppRequestContext>,
    find: @escaping FindInvite,
    pages: ReadyMadePages,
    siteAddress: String,
    pageFolder: String
) {
    router.get("/invite/{code}") { _, context -> Response in
        var page = pages.home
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
                page.preview = Preview(title: "\(invite.name), Zoe saved you a seat", picture: "/invite.jpg")
                page.address = nil
            }
            response.setCookie(inviteCookie(code, siteAddress: siteAddress))
        }
        let html = try page.html(from: pageFolder, siteAddress: siteAddress)
        response.body = ResponseBody(byteBuffer: ByteBuffer(string: html))
        return response
    }
}
