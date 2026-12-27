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
            siteAddress: "https://bowlandpage.test",
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: contentFolder, book: book) : nil,
            isDatabaseUp: { isDatabaseUp },
            findInvite: findInvite,
            diary: EmptyDiary(),
            safety: try SafetyMessages(folder: contentFolder)
        )
    }
}

/// Nobody has written anything, and nobody can.
private struct EmptyDiary: Diary {
    func trial(in browser: SessionToken, at now: Date) async throws -> Trial? { nil }
    func left(with invite: InviteCode, at now: Date) async throws -> Int { 3 }
    func save(_ writing: Writing, at now: Date) async throws -> Saved { .refused(.noInvite) }
    func days(in browser: SessionToken, at now: Date) async throws -> [Day]? { nil }
}

let contentFolder = repository.appending(path: "content")

/// The top folder of the repo.
let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
