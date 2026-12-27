import Foundation

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/`, and no database.
    static func forTests(firstBadge: Bool = false, isDatabaseUp: Bool = true) throws -> Handlers {
        let book = try Book(folder: contentFolder)
        return Handlers(
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: contentFolder, book: book) : nil,
            isDatabaseUp: { isDatabaseUp }
        )
    }
}

let contentFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
    .appending(path: "content")
