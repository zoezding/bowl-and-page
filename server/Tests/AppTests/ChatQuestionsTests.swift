import Foundation
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// The question of a badge in the chat, with its picture and its buttons. Most of these need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct ChatQuestionsTests {
    private let handlers: Handlers
    /// Beef or lentils?
    private let iron: BookSection
    private let hint: String
    private let bringsIron: PickBadge = { _ in .init(badge: "iron", food: nil) }

    init() throws {
        handlers = try Handlers.forTests()
        iron = try #require(handlers.book.section("iron"))
        hint = try #require(iron.lesson.question.example.hint)
    }

    // MARK: A press

    @Test
    func aBadgeIsColouredInFromTheChat() async throws {
        try await withBot(pickBadge: bringsIron) { bot in
            try await bot.hears("Toast")
            let asked = try #require(bot.telegram.said.last)
            #expect(asked.text == "Saved.\n\nIron\n\(iron.lesson.summary)\n\n\(iron.lesson.question.example.text)")
            #expect(asked.picture == "https://bowlandpage.test/badges/outline/iron.png" && asked.message_id == nil)
            #expect(asked.reply_markup?.inline_keyboard.map { $0.map(\.text) } == [["beef"], ["lentils"]])

            // A wrong one says why, and they can choose again right away.
            #expect(try await bot.press("lentils", under: asked) == nil)
            let again = bot.telegram.said[1]
            #expect(again.text == "\(asked.text)\n\n\(hint)" && again.buttons == ["beef"])
            // The picture stays as it is.
            #expect(again.method == "editMessageCaption" && again.message_id == 901)
            #expect(try await bot.badges() == [])

            #expect(try await bot.press("beef", under: again) == nil)
            let coloured = bot.telegram.said[2]
            let today = weekdayAndDate(day(of: .now, in: .gmt))
            #expect(
                coloured.text == """
                    Saved.

                    Iron
                    Coloured in on \(today).
                    \(iron.lesson.example.joined(separator: " "))

                    Read the page: https://bowlandpage.test/almanac/iron
                    """)
            #expect(coloured.picture == "https://bowlandpage.test/badges/colour/iron.png" && coloured.message_id == 901)
            // An empty list takes the last button away.
            #expect(coloured.reply_markup != nil && coloured.buttons.isEmpty)
            #expect(try await bot.badges() == ["iron"] && bot.telegram.said.count == 3)
            #expect(try await bot.answers() == ["iron-book lentils", "iron-book beef"])
        }
    }

    /// The whole way, with the webhook and the page.
    @Test
    func itIsColouredInOnThePageTooAndOnlyForThem() async throws {
        try await withFriendsBot { site in
            let ming = try await site.member(.init(id: "1001", email: "ming@example.com"), "Ming", in: 7)
            let lin = try await site.member(.init(id: "1002", email: "lin@example.com"), "Lin", in: 8)
            _ = try await site.write("Two eggs", in: 7)
            let found = try await ming.days(in: site.client)?.first?.entries.last
            let entry = try #require(found.flatMap { UUID(uuidString: $0.id) })
            try await bring("iron", to: entry, config: site.config)
            let question = try #require(handlers.questions.fromBook(for: "iron"))
            func button(_ words: String) throws -> String {
                ChoiceInChat(try #require(question.choice(words)), of: question, about: entry).data
            }

            // Lin has it from somewhere, and so has someone we don't know.
            let before = try await lin.stickers(in: site.client)
            #expect(try await site.press(button("beef"), in: 8, under: nil) == handlers.replies.telegram.changed)
            #expect(try await site.press(button("beef"), in: 9, under: nil) == nil)
            try await wait { !site.said(in: 9).isEmpty }
            #expect(site.said(in: 9).map(\.text) == [handlers.replies.telegram.notConnected])
            #expect(try await count("answers", config: site.config) == 0 && site.said(in: 8).isEmpty)
            #expect(try await ming.days(in: site.client)?.first?.entries.last?.badge?.coloured == nil)

            #expect(try await site.press(button("beef"), in: 7, under: nil) == nil)
            try await wait { site.said(in: 7).last?.picture?.hasSuffix("/colour/iron.png") == true }
            let badge = try await ming.days(in: site.client)?.first?.entries.last?.badge
            #expect(badge?.id == "iron" && badge?.coloured?.lesson == iron.lesson.example)
            let iron = try await ming.fromTheBook(in: site.client).coloured.first { $0.id == "iron" }
            #expect(iron?.date == badge?.coloured?.date && iron?.broughtBy?.words == "Two eggs")
            #expect(try await lin.stickers(in: site.client) == before)
        }
    }

    /// The first change is on its way when the second press comes, or already there.
    @Test(arguments: ["lentils", "beef"])
    func pressedTwiceItCountsOnce(choice: String) async throws {
        try await withBot(pickBadge: bringsIron) { bot in
            try await bot.hears("Toast")
            let asked = try #require(bot.telegram.said.last)
            _ = try await together(4) { _ in try await bot.press(choice, under: asked) }
            try await bot.press(choice, under: asked)
            #expect(try await bot.answers() == ["iron-book \(choice)"])
            // Telegram says that the message says that already. Then nothing comes below it.
            #expect(bot.telegram.said.count == 2)
            #expect(try await bot.badges() == (choice == "beef" ? ["iron"] : []))
        }
    }

    @Test
    func whatTheyDidOnThePageMeanwhileCounts() async throws {
        try await withBot(pickBadge: bringsIron) { bot in
            try await bot.hears("Toast")
            try await bot.hears("Rice")
            #expect(bot.telegram.said.count == 2)
            let entry = try await bot.entries()[0]
            let onThePage = Answer(entry: entry, badge: "iron", question: "iron-book", choice: "beef", isRight: true)
            #expect(try await bot.diary.save(onThePage, in: bot.browser, at: .now))
            // Even a wrong one only brings the message up to date, whichever entry it is about.
            for said in bot.telegram.said {
                try await bot.press("lentils", under: said)
                #expect(bot.telegram.said.last?.picture?.hasSuffix("/colour/iron.png") == true)
                #expect(bot.telegram.said.last?.buttons == [])
            }
            #expect(try await bot.answers() == ["iron-book beef"])
        }
    }

    /// Third time lucky comes for the third try. A button pressed twice is one.
    @Test
    func triesInTheChatCountToo() async throws {
        // Each of these has three choices.
        let bringsBoth: PickBadge = { facts in
            ["the-route", "water"].first { !facts.cameUp.contains($0) }.map { .init(badge: $0, food: nil) }
        }
        try await withBot(pickBadge: bringsBoth) { bot in
            func isLucky() async throws -> Bool {
                let coloured = try await bot.diary.badges(in: bot.browser, at: .now)?.coloured ?? []
                return coloured.contains { $0.id == "third-time-lucky" }
            }
            for (presses, isThird) in [
                (["stomach", "stomach", "small intestine"], false), (["olive oil", "walnuts", "cucumber"], true),
            ] {
                try await bot.hears("Toast")
                let asked = try #require(bot.telegram.said.last)
                #expect(asked.buttons.count == 3)
                for words in presses { try await bot.press(words, under: asked) }
                #expect(bot.telegram.said.last?.picture?.contains("/colour/") == true)
                #expect(try await isLucky() == isThird)
            }
        }
    }

    // MARK: Which question

    @Test
    func theQuestionIsOneThatCanBeAnsweredThere() throws {
        func asked(_ badge: EntryBadge, healthNotes: Set<EntryReading.HealthNote> = []) -> BotMessage {
            var entry = Entry(id: UUID(), words: "", time: "9:05", state: .sorted)
            entry.badge = badge
            let latest = LatestDays(days: [Day(date: "2026-12-27", entries: [entry])], healthNotes: healthNotes)
            return handlers.whatIsSaved(AnswerInChat(chat: 7, today: "2026-12-27", latest: latest))
        }
        // Nobody can tap their own words in a chat.
        let tapped = Question(
            id: "iron-own", text: "Which one?", choices: [.init(words: "beef", startsAt: 3, isRight: true)])
        #expect(asked(.init(id: "iron", ownQuestion: tapped)).text.contains(iron.lesson.question.example.text))
        // These have buttons on the page, too.
        let own = Question(
            id: "ingredient-order-own", text: "“Oats, honey, salt.” There’s more ____ than anything else.",
            choices: ["honey", "oats", "salt"].map { .init(words: $0, isRight: $0 == "oats", says: "No.") })
        let copied = asked(.init(id: "ingredient-order", ownQuestion: own))
        #expect(copied.text.hasSuffix(own.text) && copied.buttons.map { $0.map(\.text) } == [["honey"], ["oats"], ["salt"]])
        // After one they left without the right answer, there is a different one.
        let left = EntryBadge.Given(question: "iron-book", choice: "lentils", isRight: false, isElsewhere: true)
        let other = asked(.init(id: "iron", answers: [left]))
        let next = try #require(handlers.questions.next(for: "iron", after: ["iron-book"]))
        #expect(other.text.hasSuffix(next.text) && other.buttons.joined().map(\.text) == next.choices.map(\.words))
    }

    /// As on the page. The buttons of each message stay for its own question.
    @Test
    func afterAWrongAnswerTheNextEntryAsksSomethingElse() async throws {
        try await withBot(pickBadge: bringsIron) { bot in
            // Both ask the same, because nobody has answered yet. Then each is a try.
            for words in ["Toast", "Rice"] { try await bot.hears(words) }
            for (said, number) in zip(bot.telegram.said, [901, 902] as [Int64]) {
                try await bot.press("lentils", under: said, message: number)
                #expect(bot.telegram.said.last?.text.hasSuffix(hint) == true)
            }
            #expect(try await bot.answers() == ["iron-book lentils", "iron-book lentils"])

            try await bot.hears("Tea")
            let next = try #require(handlers.questions.next(for: "iron", after: ["iron-book"]))
            let asked = try #require(bot.telegram.said.last)
            #expect(next.id != "iron-book" && asked.text.hasSuffix(next.text))
            #expect(asked.buttons == next.choices.map(\.words))
            try await bot.press(try #require(next.choices.first(where: \.isRight)).words, under: asked)
            #expect(try await bot.badges() == ["iron"])
        }
    }

    /// Every choice is right there, and what it says takes the place of the lesson.
    @Test
    func aQuestionAboutAClaimComesFromTheirWords() async throws {
        let reader = StandIn { words in
            var reading = EntryReading.nothing
            reading.claims = [.init(words: words, food: "tea", saysAvoid: false, aboutDieting: false)]
            return reading
        }
        let bringsLink: PickBadge = { _ in .init(badge: "link-or-cause", food: nil) }
        try await withBot(reader: reader, pickBadge: bringsLink) { bot in
            try await bot.hears("I heard that green tea makes you live longer")
            let asked = try #require(bot.telegram.said.last)
            #expect(asked.text.hasSuffix("People who often have green tea may also ____.") && asked.buttons.count == 3)
            try await bot.press("smoke less", under: asked)
            #expect(bot.telegram.said.last?.text.contains("The green tea could be the reason") == true)
            #expect(try await bot.badges() == ["link-or-cause"])
        }
    }

    // MARK: When there is no question any more

    @Test
    func aQuestionNoLongerCountsOnceTheEntryHasChanged() async throws {
        let changed = handlers.replies.telegram.changed
        try await withBot(pickBadge: bringsIron) { bot in
            for _ in 1...2 { try await bot.hears("Toast") }
            let asked = bot.telegram.said, entries = try await bot.entries()
            #expect(try await bot.diary.undo(entries[0], in: bot.browser, at: .now))
            try await bot.diary.postgres.query("UPDATE entries SET badge = 'water'", logger: bot.diary.logger)
            for said in asked {
                #expect(try await bot.press("beef", under: said) == changed)
            }
            // Now it brings a list they have corrected, with the same question about other words.
            func order(_ choices: [String]) -> Question {
                Question(
                    id: "ingredient-order-own", text: "“…”",
                    choices: choices.map { .init(words: $0, isRight: $0 == "oats") })
            }
            let before = order(["oats", "honey", "salt"]), after = order(["almonds", "oats", "salt"])
            try await bot.diary.postgres.query(
                "UPDATE entries SET badge = 'ingredient-order', own_question = \(after)", logger: bot.diary.logger)
            func press(_ words: String) async throws -> String? {
                let button = ChoiceInChat(try #require(before.choice(words)), of: before, about: entries[1]).data
                let press = TelegramUpdate.Press(
                    id: "1", message: .init(message_id: 901, date: 0, chat: .init(id: 7, type: "private")), data: button)
                return try await bot.handlers.botAnswer(to: .init(update_id: 1, callback_query: press)).call?.text
            }
            #expect(try await press("honey") == changed)
            #expect(try await bot.answers() == [] && bot.telegram.said == asked)
            #expect(try await bot.badges() == [])
            #expect(try await press("oats") == nil)
        }
    }

    @Test
    func nothingIsAskedWhileBadgesAreStopped() async throws {
        try await withBot(pickBadge: bringsIron) { bot in
            try await bot.hears("Toast")
            let asked = bot.telegram.said
            try await bot.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: bot.diary.logger)
            #expect(try await bot.press("beef", under: asked[0]) == handlers.replies.telegram.paused)
            #expect(try await bot.answers() == [] && bot.telegram.said == asked)
            #expect(try await bot.badges() == [])
            // It waits for them.
            try await bot.diary.postgres.query("UPDATE users SET badges_stopped_at = NULL", logger: bot.diary.logger)
            #expect(try await bot.press("beef", under: asked[0]) == nil)
            #expect(try await bot.badges() == ["iron"])
        }
    }

    // MARK: Where it stands

    @Test
    func itTakesThePlaceOfDidYouEatThis() async throws {
        let reader = StandIn { sent in
            var reading = EntryReading.nothing
            if !sent.contains("I ate this") { reading.situation = .notEaten }
            return reading
        }
        try await withBot(reader: reader, pickBadge: bringsIron) { bot in
            try await bot.hears("Want pizza")
            let original = TelegramUpdate.Original(message_id: 1, date: 1_798_113_600, text: "Want pizza")
            let yes = handlers.replies.telegram.yes
            #expect(try await bot.press(yes, under: bot.telegram.said[0], message: 33, about: original) == "Saved.")
            let answer = bot.telegram.said[1]
            #expect(answer.message_id == 33 && answer.picture?.hasSuffix("/outline/iron.png") == true)
            #expect(answer.buttons == ["beef", "lentils"])
        }
    }

    /// Its words and its question are what counts.
    @Test
    func withoutThePictureTheWordsComeAlone() async throws {
        let log = Log()
        try await withBot(pickBadge: bringsIron, logger: log.logger) { bot in
            bot.telegram.cannotFetchPictures()
            try await bot.hears("Toast")
            let asked = try #require(bot.telegram.said.last)
            #expect(asked.picture == nil && asked.buttons == ["beef", "lentils"] && bot.telegram.said.count == 1)
            // Zoe should know.
            #expect(log.text.contains("refused(status: 400)") && !log.text.contains("Toast"))

            // A change that doesn't work comes below, and points at the one before.
            try await bot.press("lentils", under: asked)
            let again = bot.telegram.said[1]
            #expect(again.message_id == nil && again.reply_parameters?.message_id == 901)
            #expect(again.text.hasSuffix(hint) && again.buttons == ["beef"])
            try await bot.press("beef", under: again, message: 902)
            #expect(bot.telegram.said[2].text.contains("Read the page:") && bot.telegram.said.count == 3)
            // That is no error of its own.
            #expect(log.text.ranges(of: "Could not answer in Telegram").count == 1)
        }
    }

    // MARK: What Telegram takes

    /// 1024 characters under a picture, and 64 bytes for a button.
    @Test
    func everyQuestionAndEveryLessonFits() throws {
        let food = try #require(handlers.book.foods.max { $0.fact.count < $1.fact.count })
        for id in handlers.book.chapters.flatMap(\.sections) {
            let lesson = try #require(handlers.book.section(id)?.lesson)
            let list = String(repeating: "x", count: 160)
            // The longest list of ingredients that a question ever quotes.
            let own = lesson.question.own.map { own in
                Question(id: "\(id)-own", text: own.text + list, choices: [.init(words: "oats", isRight: true, says: own.hint)])
            }
            for question in handlers.questions.all(for: id) + [own].compactMap({ $0 }) {
                #expect(Set(question.choices.map(\.words)).count == question.choices.count)
                let wrong = question.choices.last { !$0.isRight }
                for colouredOn in [nil, "2026-09-30"] {
                    var entry = Entry(id: UUID(), words: "", time: "12:00", state: .sorted, isAboutNow: false)
                    entry.badge = EntryBadge(
                        id: id, colouredOn: colouredOn, ownQuestion: own,
                        answers: wrong.map { [.init(question: question.id, choice: $0.words, isRight: false)] } ?? [])
                    (entry.newFood, entry.mentionsHealth) = (food.id, true)
                    let days = ["2026-09-30", "2026-09-23"].map { Day(date: $0, entries: [entry]) }
                    let answer = AnswerInChat(chat: 7, today: "2026-12-27", latest: LatestDays(days: days))
                    let message = handlers.whatIsSaved(answer, asking: question)
                    #expect(message.text.contains(food.fact) && message.text.utf16.count <= 1024, "\(question.id)")
                    let buttons = message.buttons.joined()
                    #expect(buttons.count == (colouredOn == nil ? question.choices.count - (wrong == nil ? 0 : 1) : 0))
                    #expect(buttons.allSatisfy { $0.callback_data.utf8.count <= 64 })
                    // `npm run pictures` makes a PNG of each of these.
                    let drawing = message.picture?.wholeMatch(of: /\/badges\/(\w+\/[a-z-]+)\.png/)?.output.1
                    let file = contentFolder.appending(path: "badges/\(drawing ?? "").svg")
                    #expect(FileManager.default.fileExists(atPath: file.path), "\(message.picture ?? "")")
                }
            }
        }
    }

    @Test
    func aButtonStandsForOneChoiceOfOneEntry() throws {
        let entry = UUID()
        let question = try #require(handlers.questions.fromBook(for: "iron"))
        let beef = ChoiceInChat(question.choices[0], of: question, about: entry)
        #expect(ChoiceInChat(beef.data) == beef && beef.data.utf8.count == 53)
        var other = question
        other.id = "iron-1"
        let others = [
            ChoiceInChat(question.choices[1], of: question, about: entry),
            ChoiceInChat(question.choices[0], of: other, about: entry),
            ChoiceInChat(question.choices[0], of: question, about: UUID()),
        ]
        #expect(!others.contains(beef))
        for data in [nil, "", "yes", "no", entry.uuidString, "\(entry) a b", "not-an-id 0123456789abcdef"] {
            #expect(ChoiceInChat(data) == nil)
        }
    }
}

extension BotInChat {
    /// The knowledge badges they have in colour.
    fileprivate func badges() async throws -> [String] {
        try await diary.badges(in: browser, at: .now)?.coloured.map(\.id).filter { handlers.book.section($0) != nil } ?? []
    }

    /// Such as "iron-book beef", the earliest first.
    fileprivate func answers() async throws -> [String] {
        try await diary.postgres.query(
            "SELECT question || ' ' || choice FROM answers ORDER BY answered_at", logger: diary.logger
        ).collect().map { try $0.decode(String.self) }
    }

    /// The earliest first.
    fileprivate func entries() async throws -> [UUID] {
        try await diary.postgres.query("SELECT id FROM entries ORDER BY written_at", logger: diary.logger)
            .collect().map { try $0.decode(UUID.self) }
    }
}
