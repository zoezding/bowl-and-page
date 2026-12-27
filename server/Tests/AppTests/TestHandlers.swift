import BadgeRules
import Foundation

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/` and badge rules, and no database.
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
            trialBadge: askTheRules,
            isDatabaseUp: { isDatabaseUp }
        )
    }
}

/// Asks the rules that `policy/build.sh` compiled. Loading them is slow, so all tests share them.
@Sendable
func askTheRules(for entry: EntryFacts) async throws -> BroughtBadge? {
    try await sharedRules.value.trialBadge(for: entry)
}

private let sharedRules = Task {
    try await BadgeRules(
        compiledRules: URL(filePath: #filePath)
            .deletingLastPathComponent()  // AppTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // server
            .deletingLastPathComponent()
            .appending(path: "build/policy")
    )
}
