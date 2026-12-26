import Foundation
import Hummingbird

/// Every page of the book is the same file. The browser sees from the address what to show.
///
/// - Parameter pageFolder: the built page. In development there is none, and Vite sends the page.
func addBookPages(to router: Router<AppRequestContext>, book: Book, pageFolder: String) {
    let file = URL(filePath: pageFolder).appending(path: "index.html")
    let page = (try? Data(contentsOf: file)).map { ByteBuffer(bytes: $0) }

    @Sendable func send() throws -> Response {
        guard let page else {
            throw HTTPError(.notFound)
        }
        return Response(
            status: .ok,
            headers: [.contentType: "text/html; charset=utf-8"],
            body: ResponseBody(byteBuffer: page)
        )
    }

    router.get("/almanac") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/cover") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/foods") { _, _ -> Response in
        try send()
    }
    router.get("/almanac/foods/{food}") { _, context -> Response in
        guard let id = context.parameters.get("food"), book.foods.contains(where: { $0.id == id }) else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
    // Readers count chapters from 1.
    router.get("/almanac/chapters/{number}") { _, context -> Response in
        guard
            let number = context.parameters.get("number", as: Int.self),
            book.chapters.contains(where: { $0.number == number - 1 })
        else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
    router.get("/almanac/{section}") { _, context -> Response in
        guard let id = context.parameters.get("section"), book.section(id) != nil else {
            throw HTTPError(.notFound)
        }
        return try send()
    }
}
