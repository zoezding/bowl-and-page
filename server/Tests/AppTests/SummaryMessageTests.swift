import Foundation
import Logging
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// The summary that our bot sends on Monday, and after /week. These need a real PostgreSQL.
extension WeekTests {
    private static let start = "January 5 to 11\n\nBeans and lentils turned up on three days"
    private static let end = """
        Protein foods were there on three.

        To notice next week: You stayed full after three meals with beans or lentils. Does it happen again? From \
        Monday’s bean soup, Wednesday’s bean soup and Friday’s bean soup.

        The whole week: https://bowlandpage.test/week/2026-01-05
        """
    private static let ours = "\(start). \(end)"

    @Test(arguments: [
        ("2026-12-21", "December 21 to 27"), ("2026-12-28", "December 28 to January 3"),
        ("2027-02-22", "February 22 to 28"), ("2027-03-29", "March 29 to April 4"),
    ])
    func whatAWeekIsCalled(monday: String, name: String) throws {
        #expect(nameOfWeek(try #require(daysOfWeek(with: monday))) == name)
    }

    @Test
    func itArrivesOnceOnMonday() async throws {
        try await withMing { ming in
            let entries = try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats()
            for (date, clock) in [("2026-01-11", "23:00"), ("2026-01-12", "06:59")] {
                try await ming.look(at: chats, date, clock)
            }
            #expect(chats.messages == [])
            try await ming.look(at: chats, "2026-01-12", "07:00")
            #expect(chats.messages == ["7: \(Self.ours)"])

            // Not again, also when something changed since, and not in the week after.
            try await ming.look(at: chats, "2026-01-12", "07:10")
            _ = try await ming.diary.undo(entries[0], in: ming.browser, at: Ming.now("2026-01-12", "07:11"))
            try await ming.write("bean soup with beans at noon, still full at 3:00", "2026-01-12", "07:12")
            try await ming.write("bean soup with beans yesterday", "2026-01-12", "07:13")
            for (date, clock) in [("2026-01-12", "07:20"), ("2026-01-12", "21:50"), ("2026-01-19", "07:00")] {
                try await ming.look(at: chats, date, clock)
            }
            #expect(chats.messages.count == 1)
        }
    }

    @Test
    func onlyOneOfTwoServersSendsIt() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats()
            _ = try await together(4) { _ in try await ming.look(at: chats, "2026-01-12", "07:00") }
            #expect(chats.messages.count == 1)
        }
    }

    /// Someone who connects the bot later doesn't get a message in the middle of the week, nor one at night.
    @Test
    func onlyOnMondayBeforeTen() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats()
            for (date, clock) in [("2026-01-12", "22:00"), ("2026-01-13", "07:00"), ("2026-01-18", "12:00")] {
                try await ming.look(at: chats, date, clock)
            }
            #expect(chats.messages == [])
            // The server was down until then.
            try await ming.look(at: chats, "2026-01-12", "21:59")
            #expect(chats.messages.count == 1)
        }
    }

    @Test
    func itHasClaudesWordsWhenThereAreAny() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let theirs = "\(Self.start), as in Friday’s bean soup. "
            let claude = StandInClaude { _ in
                "Beans and lentils turned up on three days, as in Friday’s bean soup. Protein foods were there on three."
            }
            let chats = Chats()
            try await ming.look(at: chats, with: claude, "2026-01-12", "07:00")
            #expect(chats.messages == ["7: \(theirs)\(Self.end)"])
        }
    }

    @Test
    func withoutAnAnswerOfClaudeItHasOurs() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let claude = StandInClaude { _ in throw ReadingError.refusedRequest(status: 529, message: "Overloaded") }
            let chats = Chats()
            try await ming.look(at: chats, with: claude, "2026-01-12", "07:00")
            #expect(claude.asked.count == 1 && chats.messages == ["7: \(Self.ours)"])
        }
    }

    // MARK: When none comes

    @Test
    func withoutAChatOrACountNoneComes() async throws {
        try await withMing { ming in
            let entries = try await ming.writeAboutSoup()
            let chats = Chats()
            try await ming.look(at: chats, "2026-01-12", "07:00")
            #expect(chats.messages == [], "No chat")
            try await ming.connect(7)

            // This one isn't sorted yet, so nothing is counted.
            let waiting = try await ming.write("rice at noon", "2026-01-10", "13:00", isSorted: false)
            try await ming.look(at: chats, "2026-01-12", "07:10")
            #expect(chats.messages == [], "Not sorted")
            _ = try await ming.diary.undo(waiting, in: ming.browser, at: Ming.now("2026-01-12", "07:11"))

            _ = try await ming.diary.undo(entries[2], in: ming.browser, at: Ming.now("2026-01-12", "07:12"))
            try await ming.look(at: chats, "2026-01-12", "07:20")
            #expect(chats.messages == [], "Two days")
            try await ming.write("bean soup with beans yesterday", "2026-01-12", "07:30")
            try await ming.look(at: chats, "2026-01-12", "07:40")
            #expect(chats.messages.count == 1)
        }
    }

    /// Nobody gets a cheerful week in the morning after a hard evening.
    @Test
    func noneComesInAHardTime() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats(), logger = ming.diary.logger
            let entry = try await ming.write("slept badly", "2026-01-12", "06:30")
            for safety in ["emergency", "not_wanting_to_live", "restricting"] {
                try await ming.diary.postgres.query(
                    "UPDATE entries SET safety = \(safety) WHERE id = \(entry)", logger: logger)
                try await ming.look(at: chats, "2026-01-12", "07:00")
            }
            try await ming.diary.postgres.query("UPDATE entries SET safety = 'none' WHERE id = \(entry)", logger: logger)
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: logger)
            try await ming.look(at: chats, "2026-01-12", "07:10")
            #expect(chats.messages == [])
            #expect(try await ming.asks("/week") == ming.handlers().replies.telegram.paused)

            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: logger)
            try await ming.look(at: chats, "2026-01-12", "07:20")
            #expect(chats.messages.count == 1)
        }
    }

    // MARK: When Telegram doesn't take it

    /// Then it surely didn't arrive, and the next try comes after ten minutes.
    @Test(arguments: [429, 500, 502])
    func aBusyTelegramGetsItAgain(status: Int) async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats(failing: TelegramProblem.refused(status: status))
            try await ming.look(at: chats, "2026-01-12", "07:00")
            try await ming.look(at: chats, "2026-01-12", "07:10")
            #expect(chats.tries == 2 && chats.messages == [])
            chats.recover()
            try await ming.look(at: chats, "2026-01-12", "07:20")
            try await ming.look(at: chats, "2026-01-12", "07:30")
            #expect(chats.messages == ["7: \(Self.ours)"])
        }
    }

    /// They blocked the bot, or nobody knows whether it arrived.
    @Test(arguments: [TelegramProblem.refused(status: 403), nil])
    func otherwiseItIsNotSentAgain(problem: TelegramProblem?) async throws {
        struct TookTooLong: Error {}
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let chats = Chats(failing: problem ?? TookTooLong())
            try await ming.look(at: chats, "2026-01-12", "07:00")
            chats.recover()
            try await ming.look(at: chats, "2026-01-12", "07:10")
            #expect(chats.tries == 1 && chats.messages == [])
        }
    }

    // MARK: /week

    /// At any time, and as often as they like.
    @Test
    func weekBringsTheLastOne() async throws {
        try await withMing { ming in
            #expect(try await ming.asks("/week") == ming.handlers().replies.telegram.notConnected)
            try await ming.connect(7)
            // Hello is the only thing in that week.
            #expect(
                try await ming.asks("/week") == """
                    December 29 to January 4

                    No summary for this week. What you wrote is here: https://bowlandpage.test/week/2025-12-29
                    """)
            try await ming.writeAboutSoup()
            #expect(try await ming.asks("/week") == Self.ours)
            #expect(try await ming.asks("/week") == Self.ours)
            #expect(try await ming.asks("/week", in: 8) == ming.handlers().replies.telegram.notConnected)
        }
    }

    @Test
    func everyoneGetsTheirOwnMessage() async throws {
        try await withMing { ming in
            try await ming.writeAboutSoup()
            try await ming.connect(7)
            let code = InviteCode()
            try await ming.diary.postgres.save(Invite(name: "Lin"), under: code, logger: ming.diary.logger)
            let hello = Writing(words: "Hello", invite: code, tickedIn: .gmt)
            let lin = Ming(
                diary: ming.diary, browser: try newBrowser(await ming.diary.save(hello, at: Ming.now("2026-01-05", "12:00"))))
            for date in ["2026-01-06", "2026-01-07", "2026-01-08"] { try await lin.write("rice at noon", date, "13:00") }
            try await ming.diary.postgres.query("UPDATE entries SET state = 'sorted'", logger: ming.diary.logger)
            try await ming.diary.postgres.query(
                "UPDATE users SET google_id = '1002', expires_at = NULL WHERE google_id IS NULL", logger: ming.diary.logger)
            try await ming.connect(8, googleID: "1002")

            let chats = Chats()
            try await ming.look(at: chats, "2026-01-12", "07:00")
            let rice = """
                January 5 to 11

                Rice turned up on three days. Grain foods were there on three.

                The whole week: https://bowlandpage.test/week/2026-01-05
                """
            #expect(chats.messages.sorted() == ["7: \(Self.ours)", "8: \(rice)"])
            #expect(try await ming.asks("/week", in: 8) == rice)
            #expect(try await ming.asks("/week", in: 7) == Self.ours)
        }
    }
}

/// What our bot sent, each with the number of the chat in front.
private final class Chats: Sendable {
    private struct State {
        var messages: [String] = []
        var tries = 0
        var problem: (any Error)?
    }
    private let state: Mutex<State>

    init(failing problem: (any Error)? = nil) {
        state = Mutex(State(problem: problem))
    }

    var messages: [String] { state.withLock { $0.messages } }
    var tries: Int { state.withLock { $0.tries } }

    func recover() { state.withLock { $0.problem = nil } }

    func send(_ text: String, to chat: Int64) throws {
        try state.withLock { state in
            state.tries += 1
            if let problem = state.problem { throw problem }
            state.messages.append("\(chat): \(text)")
        }
    }
}

extension WeekTests.Ming {
    /// On three days, and it kept them full each time.
    @discardableResult
    fileprivate func writeAboutSoup() async throws -> [UUID] {
        var entries: [UUID] = []
        for date in ["2026-01-05", "2026-01-07", "2026-01-09"] {
            entries.append(try await write("bean soup with beans at noon, still full at 3:00", date, "15:10"))
        }
        return entries
    }

    fileprivate func connect(_ chat: Int64, googleID: String = "1001") async throws {
        try await diary.postgres.query(
            "INSERT INTO telegram_links (user_id, chat) SELECT id, \(chat) FROM users WHERE google_id = \(googleID)",
            logger: diary.logger)
    }

    fileprivate func handlers() throws -> Handlers {
        var handlers = try Handlers.forTests(diary: diary)
        handlers.friendsBot = FriendsBot(
            TelegramBot(token: "12:made-up"), siteAddress: "https://bowlandpage.test", logger: diary.logger)
        return handlers
    }

    /// What the bot answers right now.
    fileprivate func asks(_ text: String, in chat: Int64 = 7) async throws -> String? {
        let message = TelegramUpdate.Message(message_id: 1, date: 0, chat: .init(id: chat, type: "private"), text: text)
        return try await handlers().botAnswer(to: TelegramUpdate(update_id: 1, message: message)).call?.text
    }

    /// Runs the job once.
    fileprivate func look(
        at chats: Chats, with claude: StandInClaude? = nil, _ date: String, _ clock: String
    ) async throws {
        let now = try Self.now(date, clock), handlers = try handlers()
        let messages = SummaryMessages(
            diary: diary, text: { handlers.message(about: $0) }, send: { try chats.send($0, to: $1) }, now: { now })
        let writer = try claude.map { try WeekWriter.forTests(diary, writer: $0.writer, now: { now }) }
        await MondayMorning(diary: diary, writer: writer, messages: messages, now: { now }).lookAtLastWeek()
    }
}
