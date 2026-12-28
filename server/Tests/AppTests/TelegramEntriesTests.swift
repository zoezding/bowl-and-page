import Foundation
import Logging
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// What someone texts to our bot, and what it answers. Most of these need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct TelegramEntriesTests {
    private let ming = GoogleAccount(id: "1001", email: "ming@example.com")
    private let lin = GoogleAccount(id: "1002", email: "lin@example.com")
    private let words: Replies.Telegram

    init() throws {
        words = try Handlers.forTests().replies.telegram
    }

    // MARK: Into the diary

    @Test
    func whatSomeoneTextsIsInTheirDiaryAndBringsHelloBot() async throws {
        try await withFriendsBot { site in
            let ming = try await site.member(ming, "Ming", in: 7), lin = try await site.member(lin, "Lin", in: 8)
            let before = try await lin.days(in: site.client)
            func hasTheBadge(_ browser: Browser) async throws -> Bool {
                try await browser.stickers(in: site.client).coloured.contains { $0.id == "hello-bot" }
            }
            #expect(try await !hasTheBadge(ming))

            #expect(try await site.write("Two eggs", in: 7).text.hasPrefix("Saved."))
            #expect(try await ming.days(in: site.client)?.first?.entries.map(\.words) == ["Toast", "Two eggs"])
            #expect(try await hasTheBadge(ming))
            #expect(try await count("entries WHERE from_telegram", config: site.config) == 1)
            // It has said so, and nobody says it again.
            #expect(try await count("entries WHERE message_to_answer IS NOT NULL", config: site.config) == 0)

            #expect(try await lin.days(in: site.client) == before)
            // What Lin writes on the page brings none, although someone has written from a chat by now.
            _ = try await lin.write("Tea", in: site.client)
            #expect(try await !hasTheBadge(lin) && site.said(in: 8).isEmpty)
        }
    }

    /// Telegram does that when our answer got lost, or took too long.
    @Test
    func aMessageThatComesTwiceIsSavedOnce() async throws {
        let asked = Mutex(0)
        let reader = StandIn { _ in
            asked.withLock { $0 += 1 }
            return .nothing
        }
        try await withFriendsBot(reader: reader) { site in
            let browser = try await site.member(ming, "Ming", in: 7)
            let before = asked.withLock { $0 }
            let secret = site.secret
            let replies = try await together(4) { _ in try await site.post("Two eggs", in: 7, number: 5, secret: secret) }
            #expect(replies.allSatisfy { $0.status == .ok } && replies.filter { $0.text.contains("typing") }.count == 1)
            try await wait { !site.said(in: 7).isEmpty }
            #expect(try await site.post("Two eggs", in: 7, number: 5, secret: secret).text.isEmpty)
            // The same words in another message are another entry.
            _ = try await site.write("Two eggs", in: 7)
            #expect(site.said(in: 7).count == 2 && asked.withLock { $0 } == before + 2)
            #expect(try await browser.days(in: site.client)?.first?.entries.map(\.words) == ["Toast", "Two eggs", "Two eggs"])
        }
    }

    /// While we are away, Telegram keeps what they write.
    @Test
    func nowIsWhenTheyWroteIt() async throws {
        try await withBot { bot in
            let threeHoursAgo = Date.now - 3 * 60 * 60
            try await bot.hears("Two eggs", at: threeHoursAgo)
            // A clock that is ahead of ours.
            try await bot.hears("Tea", at: .now + 60 * 60)
            #expect(bot.telegram.said.map { $0.text.prefix(6) } == ["Saved.", "Saved."])
            let times = try await bot.times()
            #expect(abs(times[0].timeIntervalSince(threeHoursAgo)) < 1.1 && abs(times[1].timeIntervalSinceNow) < 5)
        }
    }

    // MARK: The same answers as on the page

    @Test
    func whatIsNotForTheDiaryGetsTheReplyOfThePage() async throws {
        let readings = Dictionary(uniqueKeysWithValues: RepliesTests.cases.map { ($0.words, $0.reading) })
        try await withFriendsBot(reader: StandIn { readings[$0] ?? .nothing }) { site in
            _ = try await site.member(ming, "Ming", in: 7)
            for (sent, _, reply) in RepliesTests.cases {
                let said = try await site.write(sent, in: 7)
                let link = reply.link.map { "\n\n\($0.name)\nhttps://bowlandpage.test\($0.to)" } ?? ""
                #expect(said.text == reply.reply + link, "\(sent)")
                #expect(said.buttons == (reply.offer == "meal" ? [words.yes, words.no] : []), "\(sent)")
                // With several in a row, Telegram shows which one it was.
                #expect(said.reply_parameters != nil && said.message_id == nil)
            }
            #expect(try await count("entries", config: site.config) == 1)
        }
    }

    @Test
    func whatIsSeriousGetsTheMessageOfThePageAndNothingElse() async throws {
        let safety = try SafetyMessages(folder: contentFolder)
        let kinds = EntryReading.Safety.allCases.filter { $0 != .allClear }
        let reader = StandIn { sent in
            var reading = EntryReading.nothing
            reading.safety = kinds.first { "\($0)" == sent } ?? .allClear
            return reading
        }
        for kind in kinds {
            try await withBot(reader: reader) { bot in
                try await bot.hears("\(kind)")
                let message = try #require(safety.message(for: kind, isMember: true))
                #expect(bot.telegram.said.map(\.text) == [withoutMarks(message)])
                #expect(!withoutMarks(message).contains("**") && !withoutMarks(message).contains("]("))
                // After barely eating, nothing they write brings a badge.
                try await bot.hears("Toast")
                #expect((bot.telegram.said.last?.text == words.saved) == (kind == .restricting), "\(kind)")
            }
        }
    }

    /// The words are enough for that. Nobody who may be in danger waits for Claude or the database.
    @Test
    func anEmergencyIsAnsweredAtOnceAndSavedToo() async throws {
        try await withBot(reader: StandIn { _ in throw ReadingError.wrongShape }) { bot in
            let answer = try await bot.handlers.botAnswer(to: bot.message("Ate peanuts, can’t breathe"))
            #expect(answer.call?.text == "Call 911 or your local emergency number now.")
            #expect(try await bot.states() == [])
            try await answer.afterwards?()
            #expect(try await bot.states() == ["waiting"])
            // Nothing comes after it, whatever Claude finds.
            try await bot.diary.postgres.query("UPDATE entries SET next_try_at = now()", logger: bot.diary.logger)
            try await bot.sort(with: StandIn())
            #expect(try await bot.states() == ["sorted"])
            try await bot.handlers.answerWhatIsDue(at: .now + 120)
            #expect(bot.telegram.said.isEmpty)
            // Under a photo there is nothing to save, and in a command neither.
            try await bot.hears(nil, under: "I can’t breathe")
            try await bot.hears("/ate I can’t breathe")
            #expect(try await bot.states() == ["sorted"])
        }
    }

    @Test
    func onlyWordsAreSavedAndNotTooMany() async throws {
        let asked = Mutex(0)
        let reader = StandIn { _ in
            asked.withLock { $0 += 1 }
            return .nothing
        }
        try await withBot(reader: reader) { bot in
            func atOnce(_ text: String?, under caption: String? = nil) async throws -> String? {
                let answer = try await bot.handlers.botAnswer(to: bot.message(text, under: caption))
                try await answer.afterwards?()
                return answer.call?.text
            }
            #expect(try await atOnce(nil) == "Words only for now.")
            #expect(try await atOnce(nil, under: "Ramen with an egg") == "Words only for now.")
            #expect(try await atOnce(" \n ") == "Words only for now.")
            for text in ["/today", "/badges@bowl_test_bot", "/ramen"] {
                #expect(try await atOnce(text) == "Not saved. That one was hard to read.")
            }
            // The product has this sentence.
            #expect(try await atOnce(String(repeating: "x", count: 512)) == "That’s 12 characters over. Try one meal at a time.")
            #expect(try await atOnce(String(repeating: "x", count: 501)) == "That’s 1 character over. Try one meal at a time.")
            // Like a browser, we count most emoji twice.
            #expect(try await atOnce(String(repeating: "🍜", count: 251)) == "That’s 2 characters over. Try one meal at a time.")
            let saved = try await bot.states()
            #expect(saved == [] && asked.withLock { $0 } == 0)
            #expect(try await atOnce(String(repeating: "🍜", count: 250)) == nil)
            #expect(try await bot.states() == ["sorted"])
        }
    }

    // MARK: “Did you eat this?”

    @Test
    func yesMakesItAMealOnce() async throws {
        let asked = Mutex<[String]>([])
        let reader = StandIn { sent in
            asked.withLock { $0.append(sent) }
            var reading = EntryReading.nothing
            // Even when it knows that they said yes. That counts more than what Claude thinks.
            if sent.hasPrefix("Want pizza") { reading.situation = .notEaten }
            return reading
        }
        try await withFriendsBot(reader: reader) { site in
            let browser = try await site.member(ming, "Ming", in: 7)
            let question = try await site.write("Want pizza", in: 7)
            #expect(question.text == "Not saved yet. Did you eat this?")
            #expect(question.reply_markup?.inline_keyboard.first?.map(\.callback_data) == ["yes", "no"])

            #expect(try await site.press("yes", in: 7, under: "Want pizza") == words.saved)
            try await wait { site.said(in: 7).count == 2 }
            // The answer takes the place of the question, and these buttons are gone.
            let answer = site.said(in: 7)[1]
            #expect(answer.message_id == 901 && answer.text.hasPrefix("Saved."))
            #expect(answer.reply_markup != nil && !answer.buttons.contains(words.yes))
            #expect(asked.withLock { $0.last } == "Want pizza\n\nI ate this.")
            #expect(try await site.press("yes", in: 7, under: "Want pizza") == nil)
            #expect(try await browser.days(in: site.client)?.first?.entries.map(\.words) == ["Toast", "Want pizza"])
            #expect(try await count("entries WHERE ate_it", config: site.config) == 1)
            // The same words again are another question.
            #expect(try await site.press("yes", in: 7, under: "Want pizza", message: 950) == words.saved)
        }
    }

    @Test
    func noSavesNothing() async throws {
        try await withFriendsBot { site in
            let browser = try await site.member(ming, "Ming", in: 7)
            let before = try await browser.days(in: site.client)
            #expect(try await site.press("no", in: 7, under: "Want pizza") == nil)
            try await wait { site.said(in: 7).count == 1 }
            #expect(site.said(in: 7)[0].message_id == 901 && site.said(in: 7)[0].text == words.notSaved)
            // They have deleted what they wrote, so there is nothing to save.
            #expect(try await site.press("yes", in: 7, under: nil) == nil)
            try await wait { site.said(in: 7).count == 2 }
            #expect(site.said(in: 7)[1].text == "Not saved. That one was hard to read.")
            #expect(try await site.press("something else", in: 7, under: "Want pizza") == nil)
            #expect(try await browser.days(in: site.client) == before)
        }
    }

    // MARK: The second message

    @Test
    func aLateResultComesAsASecondMessage() async throws {
        let (claude, slowAnswer) = AsyncStream.makeStream(of: Void.self)
        let reader = StandIn { _ in
            for await _ in claude {}
            // By now they have heard that it's saved, so it stays.
            var reading = EntryReading.nothing
            reading.situation = .unrelated
            return reading
        }
        try await withBot(reader: reader, patience: .milliseconds(50)) { bot in
            try await bot.hears("Two eggs")
            #expect(bot.telegram.said.map(\.text) == ["Saved. Still sorting it out."])
            try await bot.handlers.answerWhatIsDue(at: .now + 60)
            #expect(bot.telegram.said.count == 1)

            slowAnswer.finish()
            try await wait { try await bot.states() == ["sorted"] }
            // Whoever sorted it may be about to say so.
            try await bot.handlers.answerWhatIsDue()
            #expect(bot.telegram.said.count == 1)
            // During a deploy there are two servers.
            let handlers = bot.handlers, later = Date.now + 6
            _ = try await together(4) { _ in try await handlers.answerWhatIsDue(at: later) }
            #expect(bot.telegram.said.count == 2)
            #expect(bot.telegram.said[1].text.hasPrefix("Saved."))
            #expect(bot.telegram.said[1].reply_parameters?.message_id == bot.lastMessage)
        }
    }

    /// The new one finds the entry in the table, and says what came of it.
    @Test
    func whenTheServerStopsTheNextOneAnswers() async throws {
        try await withBot { bot in
            // It got as far as saving the words.
            _ = try await bot.handlers.botAnswer(to: bot.message("Two eggs"))
            try await bot.handlers.answerWhatIsDue(at: .now + 60)
            #expect(try await bot.states() == ["waiting"] && bot.telegram.said.isEmpty)
            try await bot.sort(with: StandIn())
            for _ in 1...2 { try await bot.handlers.answerWhatIsDue(at: .now + 120) }
            #expect(bot.telegram.said.count == 1 && bot.telegram.said[0].text.hasPrefix("Saved."))
        }
    }

    /// Every five seconds, by itself.
    @Test
    func theServerLooksForWhatItStillHasToSay() async throws {
        try await withFriendsBot { site in
            _ = try await site.member(ming, "Ming", in: 7)
            _ = try await site.write("Two eggs", in: 7)
            try await run(
                "UPDATE entries SET message_to_answer = 5, sorted_at = now() - interval '1 minute' WHERE from_telegram",
                config: site.config)
            try await wait { site.said(in: 7).count == 2 }
            #expect(site.said(in: 7)[1].reply_parameters?.message_id == 5)
        }
    }

    @Test
    func nothingIsSaidOnceTheyDisconnectOrWeGiveUp() async throws {
        try await withBot(reader: StandIn { _ in throw ReadingError.wrongShape }) { bot in
            try await bot.hears("Two eggs")
            #expect(bot.telegram.said.map(\.text) == [words.stillSorting])
            try await bot.diary.postgres.query("UPDATE entries SET state = 'given_up'", logger: bot.diary.logger)
            try await bot.handlers.answerWhatIsDue(at: .now + 60)
            #expect(try await bot.unanswered() == 0)

            try await bot.hears("Tea")
            #expect(try await bot.handlers.botAnswer(to: bot.message("/stop")).call?.text == words.stopped)
            try await bot.diary.postgres.query(
                "UPDATE entries SET state = 'sorted', sorted_at = now()", logger: bot.diary.logger)
            try await bot.handlers.answerWhatIsDue(at: .now + 60)
            #expect(try await bot.unanswered() == 0)
            #expect(bot.telegram.said.map(\.text) == [words.stillSorting, words.stillSorting])
            // The entries are still in their diary.
            #expect(try await bot.states() == ["sorted", "sorted"])
        }
    }

    // MARK: What it says about an entry

    @Test
    func itSaysWhenUnlessThatIsNow() async throws {
        let handlers = try Handlers.forTests()
        func saved(_ days: [(String, String, isAboutNow: Bool)]) -> String {
            let latest = LatestDays(
                days: days.map { date, time, isAboutNow in
                    Day(date: date, entries: [
                        Entry(id: UUID(), words: "eggs", time: time, state: .sorted, isVague: true, isAboutNow: isAboutNow)
                    ])
                })
            return handlers.whatIsSaved(AnswerInChat(chat: 7, message: 1, today: "2026-12-27", latest: latest)).text
        }
        #expect(saved([("2026-12-27", "9:05", isAboutNow: true)]) == "Saved.")
        #expect(saved([("2026-12-27", "8:00", isAboutNow: false)]) == "Saved to today, 8:00.")
        #expect(saved([("2026-12-26", "19:00", isAboutNow: false)]) == "Saved to Saturday, December 26, 19:00.")
        // The latest day comes first, as on the page.
        #expect(
            saved([("2026-12-27", "1:00", isAboutNow: true), ("2026-12-26", "23:30", isAboutNow: false)])
                == "Saved to Saturday, December 26, 23:30 and to today, 1:00.")
        // Written before midnight, and read after it.
        #expect(saved([("2026-12-26", "23:59", isAboutNow: true)]) == "Saved.")
    }

    @Test
    func theTimeIsTheOneClaudeFound() async throws {
        let reader = StandIn { sent in
            var reading = EntryReading.nothing
            let clock = sent.contains("at 0:01") ? "0:01" : ""
            let time = EntryReading.Time(
                day: sent.contains("yesterday") ? .yesterday : .notSaid, clock: clock, half: .notSaid, part: .notSaid)
            reading.meals = [.init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: "eggs", food: "egg")])]
            return reading
        }
        try await withBot(reader: reader) { bot in
            for text in ["eggs", "eggs yesterday"] { try await bot.hears(text) }
            #expect(bot.telegram.said[0].text.hasPrefix("Saved.\n"))
            #expect(bot.telegram.said[1].text.contains(/^Saved to [A-Z][a-z]+day, [A-Z][a-z]+ \d{1,2}, 12:00\.\n/))
        }
    }

    /// Each part is also beside the entry on the page.
    @Test
    func itSaysWhichBadgeAnEntryTouched() async throws {
        var handlers = try Handlers.forTests()
        handlers.friendsBot = FriendsBot(
            TelegramBot(token: "12:made-up"), siteAddress: "https://bowlandpage.test", logger: Logger(label: "tests"))
        func said(_ change: (inout Entry) -> Void, coloured: Set<String> = [], isStopped: Bool = false) -> [String] {
            var entry = Entry(id: UUID(), words: "eggs", time: "9:05", state: .sorted)
            change(&entry)
            let latest = LatestDays(
                days: [Day(date: "2026-12-27", entries: [entry])], isMember: true, areBadgesStopped: isStopped,
                coloured: coloured)
            return handlers.whatIsSaved(AnswerInChat(chat: 7, message: 1, today: "2026-12-27", latest: latest)).text
                .components(separatedBy: "\n\n")
        }
        let iron = try #require(handlers.book.section("iron")), eggs = try #require(handlers.book.foods.first { $0.id == "eggs" })
        let hello = try #require(handlers.book.hiddenBadge("hello-bot"))
        let badge = ["Iron\n\(iron.lesson.summary)", iron.lesson.question.example.text]

        #expect(said { $0.badge = .init(id: "iron") } == ["Saved."] + badge)
        // The question is last, right above its buttons.
        #expect(
            said { ($0.badge, $0.newFood, $0.hidden) = (.init(id: "iron"), "eggs", "hello-bot") }
                == ["Saved.", "Eggs\nNew food. \(eggs.fact)"] + badge)
        #expect(
            said { ($0.badge, $0.mentionsHealth) = (.init(id: "iron"), true) }
                == ["Saved.", handlers.safety.aboutAHealthNote] + badge)
        #expect(said { $0.hidden = "hello-bot" } == ["Saved.", "Hello, bot\n\(hello.why)"])

        let nextID = try #require(handlers.book.nextSection(without: []))
        let next = try #require(handlers.book.section(nextID))
        #expect(
            said { _ in } == [
                "Saved.",
                "Nothing new in this one. Next in the book: \(next.name). \(next.lesson.summary)\n"
                    + "https://bowlandpage.test/almanac/\(nextID)",
            ])
        // After all 47, nothing is made up. Nor for “Leftovers”: the page asks what was in it, but the bot doesn't.
        let all = Set(handlers.book.chapters.flatMap(\.sections))
        #expect(said({ _ in }, coloured: all) == ["Saved."])
        #expect(said { $0.isVague = true } == ["Saved."])
        #expect(said { $0.mentionsHealth = true }.last == handlers.safety.aboutAHealthNote)
        #expect(said({ ($0.badge, $0.mentionsHealth) = (.init(id: "iron"), true) }, isStopped: true) == ["Saved."])
    }

    // MARK: When something goes wrong

    @Test
    func itTriesOnceMoreToSaySomething() async throws {
        let log = Log()
        try await withBot(logger: log.logger) { bot in
            bot.telegram.fail(times: 1)
            try await bot.hears("Two eggs")
            #expect(bot.telegram.said.count == 1 && !log.text.contains("Could not answer in Telegram"))
            bot.telegram.fail(times: 2)
            try await bot.hears("Zebra soup")
            #expect(bot.telegram.said.count == 1)
            #expect(log.text.contains("Could not answer in Telegram") && log.text.contains("refused(status: 500)"))
            #expect(!log.text.contains("Zebra") && !log.text.contains(StandInTelegram.token))
        }
    }

    /// Then there is nobody to say it to, and nothing for Zoe to repair.
    @Test
    func whoeverBlocksTheBotIsNoError() async throws {
        let log = Log()
        try await withBot(telegram: StandInTelegram(.refuses), logger: log.logger) { bot in
            try await bot.hears("Two eggs")
            #expect(try await bot.states() == ["sorted"])
            #expect(!log.text.contains("Could not answer in Telegram"))
        }
    }

    @Test
    func anErrorAfterOurAnswerReachesZoeWithoutTheirWords() async throws {
        try await withFriendsBot { site in
            _ = try await site.member(ming, "Ming", in: 7)
            // PostgreSQL's own error quotes the whole row.
            try await run(
                "ALTER TABLE entries ADD CHECK (NOT from_telegram OR message_to_answer IS NOT NULL)", config: site.config)
            #expect(try await site.send("zebra soup", in: 7) == nil)
            try await wait { site.telegram.messages.contains { $0.hasPrefix("Could not answer an entry in Telegram") } }
            #expect(!site.telegram.messages.joined().contains("zebra"))
        }
    }
}
