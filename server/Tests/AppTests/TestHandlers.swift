import Foundation

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/`, and no database.
    static func forTests(firstBadge: Bool = false, isDatabaseUp: Bool = true) throws -> Handlers {
        let content = URL(filePath: #filePath)
            .deletingLastPathComponent()  // AppTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // server
            .deletingLastPathComponent()
            .appending(path: "content")
        let book = try Book(folder: content)
        return Handlers(
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: content, book: book) : nil,
            isDatabaseUp: { isDatabaseUp }
        )
    }
}
