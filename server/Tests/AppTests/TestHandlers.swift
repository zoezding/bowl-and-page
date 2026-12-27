import BadgeRules
import EntryReader
import Foundation
import Logging
import PostgresNIO

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/` and badge rules, and no database.
    static func forTests(
        firstBadge: Bool = false,
        isDatabaseUp: Bool = true,
        findInvite: @escaping FindInvite = { _ in nil },
        diary: any Diary = EmptyDiary()
    ) throws -> Handlers {
        let book = try Book(folder: contentFolder)
        return Handlers(
            book: book,
            firstBadge: try firstBadge ? FirstBadgeContent(folder: contentFolder, book: book) : nil,
            trialBadge: askTheRules,
            isDatabaseUp: { isDatabaseUp },
            findInvite: findInvite,
            diary: diary,
            safety: try SafetyMessages(folder: contentFolder),
            replies: try Replies(folder: contentFolder, book: book),
            sortEntry: { _, _ in .saved }
        )
    }
}

extension EntrySorter {
    /// With the messages of the real `content/`. Without `pickBadge`, no entry brings a badge.
    static func forTests(
        _ postgres: PostgresClient, reader: any EntryReader, pickBadge: @escaping PickBadge = { _ in nil },
        logger: Logger = Logger(label: "tests"), now: @escaping @Sendable () -> Date = { .now }
    ) throws -> EntrySorter {
        EntrySorter(
            postgres: postgres, reader: reader, safety: try SafetyMessages(folder: contentFolder),
            pickBadge: pickBadge, logger: logger, now: now
        )
    }
}

/// Nobody has written anything, and nobody can.
struct EmptyDiary: Diary {
    func trial(in browser: SessionToken, at now: Date) async throws -> Trial? { nil }
    func left(with invite: InviteCode, at now: Date) async throws -> Int { 3 }
    func save(_ writing: Writing, at now: Date) async throws -> Saved { .refused(.noInvite) }
    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
}

/// Says that everything is saved, without a database.
struct AlwaysWritten: Diary {
    func trial(in browser: SessionToken, at now: Date) async throws -> Trial? { nil }
    func left(with invite: InviteCode, at now: Date) async throws -> Int { 3 }
    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
    func save(_ writing: Writing, at now: Date) async throws -> Saved {
        .written(Trial(left: 2, keptUntil: "2027-01-03"), newBrowser: nil, isSorted: false)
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
