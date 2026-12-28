import Foundation
import PostgresNIO
import Synchronization
import Testing

@testable import App
@testable import EntryReader

/// Whether someone wants questions from the bot, and what happens in the chat when they answer one. When it asks is in
/// `MealtimeQuestionTests` and `AfterMealQuestionTests`. These need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct MealtimeAnswerTests {
    private let words: Replies.Telegram

    init() throws {
        words = try Handlers.forTests().replies.telegram
    }

    // MARK: Whether they want them

    @Test
    func itAsksOnceAfterTheFirstEntryFromTheChat() async throws {
        try await withBot(offersQuestions: true) { bot in
            #expect(try await bot.answer(to: "/today")?.isEmpty == false && bot.telegram.said.isEmpty)
            try await bot.hears("Two eggs")
            #expect(bot.telegram.said.first?.text.hasPrefix("Saved.") == true)
            let offer = try #require(bot.telegram.said.last)
            #expect(offer.text == words.offer)
            #expect(offer.reply_markup?.inline_keyboard.map { $0.map(\.text) } == [["At mealtimes", "After a meal"], ["Both", "No"]])
            try await bot.hears("Tea")
            #expect(bot.telegram.said.count == 3 && bot.telegram.said.last?.buttons == [])
        }
    }

    @Test(arguments: [
        ("At mealtimes", BotQuestions(atMealtimes: true)), ("After a meal", BotQuestions(afterMeals: true)),
        ("Both", BotQuestions(atMealtimes: true, afterMeals: true)),
    ])
    func eachButtonTurnsOnWhatItNames(button: String, expected: BotQuestions) async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            try await bot.press(button, under: #require(bot.telegram.said.last), message: 5002)
            let answer = try #require(bot.telegram.said.last)
            #expect(answer.method == "editMessageText" && answer.message_id == 5002 && answer.buttons.isEmpty)
            let atMealtimes = """
                From now on, the bot asks about breakfast at 8:30, lunch at 12:30 and dinner at 18:30, if you haven’t \
                written by then.


                """
            let afterMeals = "Two hours after a meal, the bot asks how it sat.\n\n"
            #expect(
                answer.text == """
                    \(expected.atMealtimes ? atMealtimes : "")\(expected.afterMeals ? afterMeals : "")\
                    You can change that in Settings: https://bowlandpage.test/settings/telegram
                    """)
            #expect(try await bot.questions() == expected)
        }
    }

    /// An old message still has its buttons. A yes to one kind doesn't turn off the other, and a no turns off both.
    @Test
    func whatAButtonDoesNotNameStaysAsItIs() async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            let offer = try #require(bot.telegram.said.last)
            func press(_ button: String) async throws -> BotQuestions? {
                try await bot.press(button, under: offer, message: 5002)
                return try await bot.questions()
            }
            #expect(try await press("After a meal") == BotQuestions(afterMeals: true))
            for button in ["At mealtimes", "After a meal"] {
                #expect(try await press(button) == BotQuestions(atMealtimes: true, afterMeals: true))
            }
            #expect(try await press("No") == BotQuestions())
        }
    }

    @Test
    func noMeansNo() async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            try await bot.press("No", under: #require(bot.telegram.said.last), message: 5002)
            #expect(bot.telegram.said.last?.message_id == 5002)
            #expect(bot.telegram.said.last?.text == "\(words.notAsking) https://bowlandpage.test/settings/telegram")
            try await bot.hears("Tea")
            #expect(bot.telegram.said.count == 4)
            #expect(try await bot.questions() == BotQuestions())
        }
    }

    /// It says the times and the meals they have set by then. With none, all of them come back.
    @Test
    func yesSaysWhatItAsksAbout() async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            let offer = try #require(bot.telegram.said.last)
            func meals(_ meals: [Mealtimes.Meal]) async throws -> String? {
                var change = SettingsChange()
                change.mealtimes = Mealtimes(breakfast: 7 * 60 + 5, lunch: 13 * 60, dinner: 23 * 60 + 45)
                change.questions = BotQuestions(meals: meals)
                _ = try await bot.diary.settings(in: bot.browser, changing: change, at: .now)
                try await bot.press("At mealtimes", under: offer, message: 5002)
                let answer = try #require(bot.telegram.said.last?.text.split(separator: ", if").first)
                return answer.split(separator: "asks about ").last.map(String.init)
            }
            #expect(try await meals([.dinner]) == "dinner at 0:15")
            #expect(try await meals([.lunch, .breakfast]) == "breakfast at 7:35 and lunch at 13:30")
            #expect(try await meals([]) == "breakfast at 7:35, lunch at 13:30 and dinner at 0:15")
            // The other kind doesn't look at the ticks, and leaves them alone.
            #expect(try await meals([.lunch]) == "lunch at 13:30")
            try await bot.press("No", under: offer, message: 5002)
            _ = try await bot.diary.settings(in: bot.browser, changing: .init(questions: BotQuestions(meals: [])), at: .now)
            try await bot.press("After a meal", under: offer, message: 5002)
            #expect(try await bot.questions() == BotQuestions(meals: [], afterMeals: true))
        }
    }

    /// Whoever knows about them from Settings isn't asked.
    @Test
    func noOfferAfterTheyFoundThemInSettings() async throws {
        try await withBot(offersQuestions: true) { bot in
            var change = SettingsChange()
            change.questions = BotQuestions(meals: [.lunch])
            _ = try await bot.diary.settings(in: bot.browser, changing: change, at: .now)
            try await bot.hears("Two eggs")
            #expect(bot.telegram.said.count == 1)
        }
    }

    @Test
    func noOfferWhenSomethingIsSerious() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            if words == "Barely ate" { reading.safety = .restricting }
            if words == "Dizzy" { reading.safety = .dizzyOrShaky }
            return reading
        }
        try await withBot(reader: reader, offersQuestions: true) { bot in
            func isOffered() -> Bool { bot.telegram.said.contains { $0.text == words.offer } }
            func change(_ query: PostgresQuery) async throws {
                try await bot.diary.postgres.query(query, logger: bot.diary.logger)
            }
            // Badges stop, and nothing cheerful comes for a day.
            for text in ["Barely ate", "Two eggs"] { try await bot.hears(text) }
            #expect(!isOffered())
            try await change("UPDATE users SET badges_stopped_at = NULL")
            try await bot.hears("Two eggs")
            #expect(!isOffered())
            // A day later it could, but not while badges are stopped.
            try await change("UPDATE entries SET written_at = written_at - interval '1 day'")
            try await change("UPDATE users SET badges_stopped_at = now() - interval '1 day'")
            try await bot.hears("Two eggs")
            #expect(!isOffered())
            try await change("UPDATE users SET badges_stopped_at = NULL")
            try await bot.hears("Dizzy")
            #expect(!isOffered())
            try await bot.hears("Two eggs")
            #expect(isOffered())
        }
    }

    /// When Claude took long, the answer is a second message, and the offer comes after that.
    @Test
    func aLateAnswerBringsTheOfferToo() async throws {
        try await withBot(offersQuestions: true) { bot in
            let entry = ChatEntry(words: "Two eggs", chat: 7, key: "1", message: 1)
            _ = try await bot.diary.save(entry, at: .now - 60)
            try await bot.sort(with: StandIn())
            try await bot.handlers.answerWhatIsDue(at: .now + 3600)
            #expect(bot.telegram.said.count == 2 && bot.telegram.said.last?.text == words.offer)
        }
    }

    @Test
    func whileBadgesAreStoppedNothingIsTurnedOn() async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            let said = bot.telegram.said, offer = try #require(said.last)
            try await bot.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: bot.diary.logger)
            #expect(try await bot.press("Both", under: offer, message: 5002) == words.paused)
            #expect(bot.telegram.said == said)
            #expect(try await bot.questions() == BotQuestions())
        }
    }

    @Test
    func aChatThatIsNotConnectedOnlyHearsThat() async throws {
        try await withBot(offersQuestions: true) { bot in
            try await bot.hears("Two eggs")
            let offer = try #require(bot.telegram.said.last)
            #expect(try await bot.diary.disconnect(7))
            for button in ["At mealtimes", "After a meal", "Both", "No"] {
                #expect(try await bot.press(button, under: offer, message: 5002) == nil)
                #expect(bot.telegram.said.last?.text == words.notConnected)
            }
        }
    }

    // MARK: “I didn’t eat”

    @Test
    func theButtonSavesItWithoutClaude() async throws {
        let asked = Mutex(0)
        let reader = StandIn { _ in
            asked.withLock { $0 += 1 }
            return .nothing
        }
        try await withBot(reader: reader) { bot in
            let lunch = try await bot.asksAboutLunch()
            let question = try #require(bot.telegram.said.first)
            #expect(question.text == "What did you have for lunch?" && question.buttons == ["I didn’t eat"])
            for _ in 1...2 { try await bot.press("I didn’t eat", under: question, message: 5001) }
            let answer = try #require(bot.telegram.said.last)
            #expect(bot.telegram.said.count == 2 && answer.message_id == 5001 && answer.buttons.isEmpty)
            #expect(answer.text == "What did you have for lunch?\n\nSaved: “I didn’t eat”.")
            #expect(try await bot.states() == ["sorted"] && asked.withLock { $0 } == 0)

            // It is about lunch, brings nothing, and nobody tells them what to read next.
            let latest = try #require(try await bot.diary.days(in: bot.browser, at: .now))
            let entry = try #require(latest.days.flatMap(\.entries).first)
            #expect(entry.words == "I didn’t eat" && entry.time == lunch && entry.safety == .allClear)
            let shown = bot.handlers.shown(entry, in: latest)
            #expect(shown.next == nil && shown.badge == nil && shown.help == nil)
            #expect(latest.areBadgesStopped == false)
        }
    }

    @Test(arguments: ["I didn’t eat", "i didn't eat", "I didn't eat."])
    func typedItIsTheSame(answer: String) async throws {
        let reader = StandIn { _ in throw ReadingError.refusedRequest(status: 529, message: "Overloaded") }
        try await withBot(reader: reader) { bot in
            let lunch = try await bot.asksAboutLunch()
            #expect(try await bot.answer(to: answer) == "Saved.")
            #expect(try await bot.states() == ["sorted"] && bot.telegram.said.count == 1)
            #expect(try await bot.days().map(\.time) == [lunch])
        }
    }

    /// Without a question before it, Claude reads it like any other entry.
    @Test
    func withoutAQuestionItIsAnEntry() async throws {
        let read = Mutex<[String]>([])
        let reader = StandIn { words in
            read.withLock { $0.append(words) }
            return .nothing
        }
        try await withBot(reader: reader) { bot in
            try await bot.hears("I didn’t eat")
            #expect(read.withLock { $0 } == ["I didn’t eat"])
        }
    }

    @Test
    func theButtonOnlyCountsWhereTheQuestionWasAsked() async throws {
        try await withBot { bot in
            try await bot.asksAboutLunch()
            let question = try #require(bot.telegram.said.first)
            // Connected again, the chat still has the message.
            #expect(try await bot.diary.disconnect(7))
            #expect(try await bot.press("I didn’t eat", under: question, message: 5001) == nil)
            #expect(bot.telegram.said.last?.text == words.notConnected)
            guard case .code(let code, _) = try await bot.diary.linkToTelegram(in: bot.browser, tickedIn: nil, at: .now)
            else { return #expect(Bool(false)) }
            _ = try await bot.diary.connect(7, with: code, at: .now)
            #expect(try await bot.press("I didn’t eat", under: question, message: 5001) == words.tooLate)
            #expect(try await bot.states() == [] && bot.telegram.said.count == 2)
        }
    }

    // MARK: Other answers

    /// "Nope" is an answer, and without a question nobody knows what to.
    @Test
    func whatClaudeCannotReadIsStillAnAnswer() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            reading.situation = words.hasSuffix("Nope") ? .unreadable : words.hasSuffix("Skipped it") ? .unrelated : .log
            return reading
        }
        try await withBot(reader: reader) { bot in
            try await bot.hears("Nope")
            #expect(bot.telegram.said.last?.text.hasPrefix("Not saved.") == true)
            for (number, answer) in ["Nope", "Skipped it"].enumerated() {
                let lunch = try await bot.asksAboutLunch()
                try await bot.hears(answer)
                #expect(bot.telegram.said.last?.text.hasPrefix("Saved to ") == true)
                #expect(bot.telegram.said.last?.text.contains(", \(lunch).") == true)
                #expect(bot.telegram.said.last?.text.contains("Nothing new") == false)
                #expect(try await bot.days().map(\.words).contains(answer))
                #expect(try await bot.states() == Array(repeating: "sorted", count: number + 1))
                // So the next question can come.
                try await bot.diary.postgres.query(
                    "UPDATE entries SET written_at = written_at - interval '1 day'", logger: bot.diary.logger)
                try await bot.diary.postgres.query("DELETE FROM bot_prompts", logger: bot.diary.logger)
            }
        }
    }

    /// The same after a meal. "Meh" is about lunch, and stands at the time they wrote it. And whoever says now that they
    /// didn't eat isn't talking about the button.
    @Test(arguments: ["Meh", "I didn’t eat"])
    func howItSatIsKeptEvenIfClaudeCannotReadIt(answer: String) async throws {
        let read = Mutex<[String]>([])
        let reader = StandIn { words in
            read.withLock { $0.append(words) }
            var reading = EntryReading.nothing
            reading.situation = .unreadable
            return reading
        }
        try await withBot(reader: reader) { bot in
            try await bot.diary.postgres.query(
                """
                INSERT INTO bot_prompts (user_id, day, meal, asked_at, message, eaten_at)
                SELECT user_id, current_date, 'lunch', now() - interval '1 minute', 5001, now() - interval '2 hours'
                FROM telegram_links
                """, logger: bot.diary.logger)
            let start = Date.now
            #expect(try await bot.answer(to: answer) == nil)
            #expect(read.withLock { $0 } == ["After lunch: \(answer)"])
            #expect(bot.telegram.said.map(\.text) == ["Saved."])
            let entry = try #require(try await bot.days().first)
            #expect(entry.words == answer && [start, .now].map { time(of: $0, in: .gmt) }.contains(entry.time))
        }
    }

    @Test
    func whatSomeoneElseAteIsNoAnswer() async throws {
        let reader = StandIn { _ in
            var reading = EntryReading.nothing
            reading.situation = .notEaten
            return reading
        }
        try await withBot(reader: reader) { bot in
            try await bot.asksAboutLunch()
            try await bot.hears("My son had pancakes")
            #expect(bot.telegram.said.last?.buttons == [words.yes, words.no])
            #expect(try await bot.states() == [])
        }
    }

    /// The number of the message comes from Telegram.
    @Test
    func aReplyToTheQuestionIsTheAnswer() async throws {
        let read = Mutex<[String]>([])
        let reader = StandIn { words in
            read.withLock { $0.append(words) }
            return .nothing
        }
        try await withBot(reader: reader) { bot in
            try await bot.asksAboutLunch()
            try await bot.hears("Toast", replyTo: 4999)
            try await bot.hears("Ramen", replyTo: 5001)
            #expect(read.withLock { $0 } == ["Toast", "Lunch: Ramen"])
        }
    }

    // MARK: Two people

    @Test
    func nobodyAnswersForSomeoneElse() async throws {
        let ming = GoogleAccount(id: "1001", email: "ming@example.com"), lin = GoogleAccount(id: "1002", email: "lin@example.com")
        try await withFriendsBot { site in
            _ = try await site.member(ming, "Ming", in: 7)
            let lin = try await site.member(lin, "Lin", in: 8)
            try await run(
                "INSERT INTO bot_prompts SELECT user_id, '2026-12-24', 'lunch', now(), 5001 FROM telegram_links WHERE chat = 7",
                config: site.config)
            let button = "none lunch 2026-12-24"
            #expect(try await site.press(button, in: 8, under: nil) == words.tooLate)
            #expect(try await count("entries", config: site.config) == 2)

            let on = "telegram_links WHERE mealtime_questions_since IS NOT NULL AND after_meal_questions_since IS NOT NULL"
            #expect(try await site.press("ask both", in: 7, under: nil) == nil)
            #expect(try await count(on, config: site.config) == 1)
            #expect(try await site.press("ask both", in: 8, under: nil) == nil)
            #expect(try await site.press("quiet", in: 8, under: nil) == nil)
            #expect(try await count("\(on) AND chat = 7", config: site.config) == 1)

            #expect(try await site.press(button, in: 7, under: nil) == nil)
            #expect(try await count("entries", config: site.config) == 3)
            #expect(try await lin.days(in: site.client)?.flatMap(\.entries).map(\.words) == ["Toast"])
        }
    }
}

extension BotInChat {
    /// They have turned the questions on, and lunch was 31 minutes ago.
    ///
    /// - Returns: when that was, as a clock shows it.
    @discardableResult
    fileprivate func asksAboutLunch() async throws -> String {
        let now = Date.now
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let parts = calendar.dateComponents([.hour, .minute], from: now - 31 * 60)
        try await diary.postgres.query(
            """
            UPDATE users SET lunch = time '0:00' + \((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) * interval '1 minute'
            """, logger: diary.logger)
        try await diary.postgres.query(
            """
            UPDATE telegram_links SET mealtime_questions_since = now() - interval '1 day',
              meals_not_asked = '{breakfast,dinner}'
            """, logger: diary.logger)
        let bot = try #require(handlers.friendsBot)
        await BotPrompts(
            diary: diary, words: handlers.replies.telegram, send: { try await bot.send($0, to: $1) }, now: { now }
        ).askWhoIsDue()
        return time(of: now - 31 * 60, in: .gmt)
    }

    fileprivate func questions() async throws -> BotQuestions? {
        try await diary.settings(in: browser, changing: .init(), at: .now)?.questions
    }

    fileprivate func days() async throws -> [Entry] {
        try await diary.days(in: browser, at: .now)?.days.flatMap(\.entries) ?? []
    }
}
