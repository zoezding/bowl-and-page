import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// What a browser sends along when a page of the site asks for something.
let fromOurPage: HTTPFields = [.init("Sec-Fetch-Site")!: "same-origin"]

/// The whole server, with an empty database and the page before Vite builds it.
func withSite(
    reader: (any EntryReader)? = StandIn(),
    google: Google? = nil,
    bot: TestBot? = nil,
    friendsBot: TelegramBot? = nil,
    resend: Resend? = nil,
    isOpen: Bool = false,
    isListed: Bool = false,
    settings: [AbsoluteConfigKey: ConfigValue] = [:],
    over setup: TestingSetup = .router,
    _ test: @Sendable (any TestClientProtocol, ConfigReader) async throws -> Void
) async throws {
    try await withEmptyDatabase { name in
        let ours: [AbsoluteConfigKey: ConfigValue] = [
            "database.name": ConfigValue(.string(name), isSecret: false),
            "content.path": ConfigValue(.string(contentFolder.path()), isSecret: false),
            "page.folder": ConfigValue(.string(repository.appending(path: "web").path()), isSecret: false),
            "site.address": ConfigValue(.string("https://bowlandpage.test"), isSecret: false),
            "open.to.everyone": ConfigValue(.bool(isOpen), isSecret: false),
            "listed.in.search.engines": ConfigValue(.bool(isListed), isSecret: false),
        ]
        let config = testConfig(overrides: ours.merging(settings) { _, theirs in theirs })
        try await buildApplication(
            config: config, reader: reader, google: google, bot: bot, friendsBot: friendsBot, resend: resend
        ).test(setup) { client in
            try await test(client, config)
        }
    }
}

/// Runs the command that makes an invite, and takes the code out of the link it answers with.
func newCode(_ arguments: [String], config: ConfigReader) async throws -> String {
    let answer = try await makeInvite(arguments, config: config)
    let link = try #require(answer.split(separator: "\n").first)
    #expect(link.hasPrefix("https://bowlandpage.test/invite/"))
    return try #require(link.split(separator: "/").last.map(String.init))
}

/// The diary without the rest of the server, so a test can say what time it is.
func withDiary(_ test: (DatabaseDiary, InviteCode) async throws -> Void) async throws {
    let logger = Logger(label: "tests")
    try await withEmptyDatabase { name in
        var configuration = try testDatabase()
        configuration.database = name
        try await withClient(configuration) { postgres in
            try await setUpTables(in: postgres, logger: logger)
            let code = InviteCode()
            try await postgres.save(Invite(name: "Ming"), under: code, logger: logger)
            let table = try FoodTable(folder: contentFolder)
            let hidden = HiddenBadges(book: try Book(folder: contentFolder))
            try await test(
                DatabaseDiary(postgres: postgres, logger: logger, table: table, hidden: hidden, trialEntries: 20),
                code)
        }
    }
}

/// Does the same thing several times at the same moment, like someone who presses twice.
func together<Answer: Sendable>(
    _ times: Int, _ work: @escaping @Sendable (Int) async throws -> Answer
) async throws -> [Answer] {
    try await withThrowingTaskGroup(of: Answer.self) { group in
        for number in 1...times {
            group.addTask { try await work(number) }
        }
        return try await group.reduce(into: []) { $0.append($1) }
    }
}

/// The key to the diary that a first entry opened.
func newBrowser(_ saved: Saved) throws -> SessionToken {
    guard case .written(_, let browser, _, _) = saved else { throw NotWritten() }
    return try #require(browser)
}

private struct NotWritten: Error {}

/// Takes the place of Claude. By default it finds nothing in an entry.
struct StandIn: EntryReader {
    let version = "stand-in"
    var reads: @Sendable (String) async throws -> EntryReading = { _ in .nothing }
    /// What each answer costs, in millionths of a US dollar.
    var price = 0

    func read(_ entry: String, spent: @Sendable (Int) async -> Void) async throws -> EntryReading {
        await spent(price)
        return try await reads(entry)
    }
}

/// A Claude that words a week the way the test wants it.
struct StandInWriter: SummaryWriter {
    var writes: @Sendable (String) async throws -> String
    var price = 0

    func write(about facts: String, spent: @Sendable (Int) async -> Void) async throws -> String {
        await spent(price)
        return try await writes(facts)
    }
}

extension EntryReading {
    /// An ordinary entry, with nothing in it that we know.
    static let nothing = EntryReading(
        safety: .allClear, situation: .log, question: .notAsked, inEnglish: true,
        healthNotes: [], aboutSection: "none", meals: [], feelings: [], claims: []
    )
}
