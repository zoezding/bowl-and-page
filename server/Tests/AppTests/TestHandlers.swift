import BadgeRules
import Foundation

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/` and badge rules, and no database.
    static func forTests(
        firstBadge: Bool = false,
        isDatabaseUp: Bool = true,
        findInvite: @escaping FindInvite = { _ in nil }
    ) throws -> Handlers {
        let book = try Book(folder: contentFolder)
        return Handlers(
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: contentFolder, book: book) : nil,
            trialBadge: askTheRules,
            isDatabaseUp: { isDatabaseUp },
            findInvite: findInvite
        )
    }
}

/// Asks the rules that `policy/build.sh` compiled. Loading them is slow, so all tests share them.
@Sendable
func askTheRules(for entry: EntryFacts) async throws -> BroughtBadge? {
    try await sharedRules.value.trialBadge(for: entry)
}

private let sharedRules = Task { try await BadgeRules(compiledRules: compiledRules) }

let compiledRules = repository.appending(path: "build/policy")
let contentFolder = repository.appending(path: "content")

/// The top folder of the repo.
let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
