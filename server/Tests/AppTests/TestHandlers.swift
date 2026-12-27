import Foundation

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/`, and no database.
    static func forTests(
        firstBadge: Bool = false,
        isDatabaseUp: Bool = true,
        findInvite: @escaping FindInvite = { _ in nil }
    ) throws -> Handlers {
        let book = try Book(folder: contentFolder)
        return Handlers(
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: contentFolder, book: book) : nil,
            isDatabaseUp: { isDatabaseUp },
            findInvite: findInvite
        )
    }
}

let contentFolder = repository.appending(path: "content")

/// The top folder of the repo.
let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
