import Foundation
import Testing

@testable import App
@testable import EntryReader

/// When our bot asks “How did lunch sit?”, when it doesn't, and which meal the answer belongs to. The clock is made up,
/// and the time zone is Toronto. These need a real PostgreSQL.
@Suite(.timeLimit(.minutes(1)))
struct AfterMealQuestionTests {
    private let words: Replies.Telegram

    init() throws {
        words = try Handlers.forTests().replies.telegram
    }

    /// Someone who turned these questions on before breakfast on January 5.
    private func withMing(
        atMealtimes: Bool = false, _ test: (WeekTests.Ming, Phone) async throws -> Void
    ) async throws {
        try await WeekTests().withMing { ming in
            try await ming.connect(7)
            try await ming.turnOn(atMealtimes: atMealtimes, afterMeals: true, "2026-01-05", "06:00")
            try await test(ming, Phone())
        }
    }

    // MARK: When it asks

    @Test
    func twoHoursAfterTheyAte() async throws {
        try await withMing { ming, phone in
            try await ming.write("oatmeal", "2026-01-05", "08:10")
            for clock in ["08:40", "10:05"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == [])
            for clock in ["10:10", "10:15"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == ["7: How did breakfast sit?"] && phone.messages.first?.buttons == [])

            try await ming.write("rice at noon", "2026-01-05", "12:40")
            try await ming.write("bread", "2026-01-05", "18:30")
            for clock in ["13:55", "14:00", "14:40", "20:29", "20:30"] {
                try await ming.look(at: phone, "2026-01-05", clock)
            }
            #expect(phone.said.dropFirst() == ["7: How did lunch sit?", "7: How did dinner sit?"])
        }
    }

    /// Two plates are one lunch. The next day has another one.
    @Test
    func onceForEachMeal() async throws {
        try await withMing { ming, phone in
            for clock in ["11:00", "13:00"] { try await ming.write("rice", "2026-01-05", clock) }
            for clock in ["13:00", "13:05", "15:00", "15:05"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == ["7: How did lunch sit?"])
            try await ming.write("rice", "2026-01-06", "12:00")
            try await ming.look(at: phone, "2026-01-06", "14:00")
            #expect(phone.said.count == 2)
        }
    }

    /// The closest mealtime of Settings says which meal it was, and it can be two hours away.
    @Test
    func aSnackIsLeftOut() async throws {
        try await withMing { ming, phone in
            for clock in ["14:01", "15:59"] { try await ming.write("bread", "2026-01-05", clock) }
            for clock in ["16:01", "16:30", "17:59", "18:30"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == [])
            try await ming.write("bread", "2026-01-06", "14:00")
            try await ming.look(at: phone, "2026-01-06", "16:00")
            #expect(phone.said == ["7: How did lunch sit?"])

            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 8 * 60, lunch: 12 * 60, dinner: 17 * 60) }
            try await ming.write("bread", "2026-01-07", "15:59")
            try await ming.look(at: phone, "2026-01-07", "17:59")
            #expect(phone.said.last == "7: How did dinner sit?")
        }
    }

    /// Neither a snack nor a meal it has asked about stands in the way of the next one.
    @Test
    func twoMealsInOneHour() async throws {
        try await withMing { ming, phone in
            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 8 * 60, lunch: 13 * 60, dinner: 17 * 60) }
            for clock in ["10:30", "11:10"] { try await ming.write("bread", "2026-01-05", clock) }
            try await ming.look(at: phone, "2026-01-05", "13:10")
            #expect(phone.said == ["7: How did lunch sit?"])
            for clock in ["14:50", "15:10"] { try await ming.write("rice", "2026-01-06", clock) }
            for clock in ["16:50", "17:10", "17:15"] { try await ming.look(at: phone, "2026-01-06", clock) }
            #expect(phone.said.dropFirst() == ["7: How did lunch sit?", "7: How did dinner sit?"])
        }
    }

    /// The ticks are for the other kind of questions.
    @Test
    func aMealTurnedOffAtMealtimesStillCounts() async throws {
        try await withMing { ming, phone in
            try await ming.change { $0.questions = BotQuestions(atMealtimes: true, meals: [.dinner], afterMeals: true) }
            try await ming.look(at: phone, "2026-01-05", "12:30")
            #expect(phone.said == [])
            try await ming.write("rice", "2026-01-05", "12:40")
            try await ming.look(at: phone, "2026-01-05", "14:40")
            #expect(phone.said == ["7: How did lunch sit?"])
        }
    }

    // MARK: When it doesn't

    @Test
    func aMealTheyAddLaterIsLeftOut() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice at noon", "2026-01-05", "14:01")
            for (date, clock) in [("2026-01-05", "14:01"), ("2026-01-05", "14:30"), ("2026-01-06", "14:00")] {
                try await ming.look(at: phone, date, clock)
            }
            #expect(phone.said == [])
            try await ming.write("rice at noon", "2026-01-06", "14:00")
            try await ming.look(at: phone, "2026-01-06", "14:01")
            #expect(phone.said.count == 1)
        }
    }

    @Test
    func notAtNight() async throws {
        try await withMing { ming, phone in
            try await ming.change { $0.mealtimes = Mealtimes(breakfast: 5 * 60, lunch: 12 * 60, dinner: 20 * 60) }
            try await ming.write("rice", "2026-01-05", "20:00")
            for (date, clock) in [("2026-01-05", "22:00"), ("2026-01-05", "22:55"), ("2026-01-06", "07:00")] {
                try await ming.look(at: phone, date, clock)
            }
            #expect(phone.said == [])

            try await ming.write("oatmeal", "2026-01-06", "04:30")
            for clock in ["06:30", "06:59"] { try await ming.look(at: phone, "2026-01-06", clock) }
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-06", "07:00")
            try await ming.write("rice", "2026-01-06", "19:59")
            try await ming.look(at: phone, "2026-01-06", "21:59")
            #expect(phone.said == ["7: How did breakfast sit?", "7: How did dinner sit?"])
        }
    }

    /// Such as when the server was down.
    @Test
    func anHourLaterItIsLeftOut() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06"] { try await ming.write("rice", date, "12:00") }
            for clock in ["15:00", "15:05"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-06", "14:59")
            #expect(phone.said.count == 1)
        }
    }

    @Test
    func onlyWhileTheyWantIt() async throws {
        try await WeekTests().withMing { ming in
            let phone = Phone()
            try await ming.connect(7)
            for clock in ["12:00", "12:10"] { try await ming.write("rice", "2026-01-05", clock) }
            // The other kind doesn't ask for this one.
            try await ming.turnOn(atMealtimes: true, "2026-01-05", "13:00")
            try await ming.look(at: phone, "2026-01-05", "14:01")
            #expect(phone.said == [])
            // Too late for noon, but not for 12:10.
            try await ming.turnOn(afterMeals: true, "2026-01-05", "14:02")
            try await ming.look(at: phone, "2026-01-05", "14:05")
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-05", "14:10")
            #expect(phone.said == ["7: How did lunch sit?"])

            try await ming.write("rice", "2026-01-05", "18:00")
            // A second yes doesn't start anew.
            try await ming.turnOn(afterMeals: true, "2026-01-05", "20:01")
            try await ming.change(at: "20:01") { $0.questions = BotQuestions(afterMeals: true) }
            try await ming.look(at: phone, "2026-01-05", "20:02")
            #expect(phone.said.count == 2)

            try await ming.write("rice", "2026-01-06", "12:00")
            try await ming.diary.turnOffQuestions(in: 7)
            try await ming.look(at: phone, "2026-01-06", "14:00")
            #expect(phone.said.count == 2)
        }
    }

    @Test
    func notWhenTheyHaveSaidHowItSat() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            try await ming.write("sleepy", "2026-01-05", "13:00")
            try await ming.look(at: phone, "2026-01-05", "14:00")
            #expect(phone.said == [])
            // What they felt while they ate says nothing about later.
            try await ming.write("rice at noon, still full at 12:00", "2026-01-06", "12:05")
            try await ming.look(at: phone, "2026-01-06", "14:00")
            #expect(phone.said.count == 1)
        }
    }

    /// In the same entry, or in one after it.
    @Test
    func notWhenSomethingSoundedSerious() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice, dizzy", "2026-01-05", "12:00")
            try await ming.look(at: phone, "2026-01-05", "14:00")
            try await ming.write("rice", "2026-01-06", "12:00")
            try await ming.write("dizzy", "2026-01-06", "13:00")
            try await ming.look(at: phone, "2026-01-06", "14:00")
            #expect(phone.said == [])
            // The next meal is a new one.
            try await ming.write("rice", "2026-01-06", "18:00")
            try await ming.look(at: phone, "2026-01-06", "20:00")
            #expect(phone.said == ["7: How did dinner sit?"])
        }
    }

    @Test(arguments: ["emergency", "not_wanting_to_live", "restricting"])
    func notForADayAfterSomethingVerySerious(safety: String) async throws {
        try await withMing { ming, phone in
            let entry = try await ming.write("tea", "2026-01-05", "09:00")
            try await ming.diary.postgres.query(
                "UPDATE entries SET safety = \(safety) WHERE id = \(entry)", logger: ming.diary.logger)
            for (date, clock) in [("2026-01-05", "12:00"), ("2026-01-05", "18:00"), ("2026-01-06", "07:05")] {
                try await ming.write("rice", date, clock)
            }
            for (date, clock) in [("2026-01-05", "14:00"), ("2026-01-05", "20:00")] {
                try await ming.look(at: phone, date, clock)
            }
            #expect(phone.said == [])
            try await ming.look(at: phone, "2026-01-06", "09:05")
            #expect(phone.said == ["7: How did breakfast sit?"])
        }
    }

    @Test
    func notWhileBadgesAreStopped() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            try await ming.diary.postgres.query("UPDATE users SET badges_stopped_at = now()", logger: ming.diary.logger)
            try await ming.look(at: phone, "2026-01-05", "14:00")
            #expect(phone.said == [])
            #expect(try await ming.turnOn(afterMeals: true, "2026-01-05", "14:01") == .init(areBadgesStopped: true))
        }
    }

    /// Nobody knows yet whether there is something serious in it.
    @Test
    func notWhileAnEntryWaits() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            let entry = try await ming.write("tea", "2026-01-05", "13:59", isSorted: false)
            try await ming.look(at: phone, "2026-01-05", "14:00")
            #expect(phone.said == [])
            try await ming.sort(entry, "2026-01-05", "14:01")
            try await ming.look(at: phone, "2026-01-05", "14:05")
            #expect(phone.said.count == 1)
        }
    }

    // MARK: Once

    @Test
    func onlyOneOfTwoServersAsks() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06", "2026-01-07"] {
                try await ming.write("rice", date, "12:00")
                _ = try await together(4) { _ in try await ming.look(at: phone, date, "14:00") }
            }
            #expect(phone.said.count == 3)
        }
    }

    /// When Telegram surely didn't get it, the next try comes after five minutes.
    @Test
    func aBusyTelegramGetsItAgain() async throws {
        try await withMing(atMealtimes: true) { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.text("rice", "2026-01-05", "12:35")
            phone.fail(TelegramProblem.refused(status: 429))
            for clock in ["14:00", "14:05"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.tries == 3 && phone.said.count == 1)
            phone.recover()
            for clock in ["14:10", "14:15"] { try await ming.look(at: phone, "2026-01-05", clock) }
            #expect(phone.said == ["7: What did you have for lunch?", "7: How did lunch sit?"])
            // Each still knows its own message.
            #expect(try await ming.text("beans", "2026-01-05", "14:20", repliesTo: 1) == "Lunch: beans")
            #expect(try await ming.text("heavy", "2026-01-05", "14:25", repliesTo: 2) == "After lunch: heavy")

            try await ming.write("rice", "2026-01-06", "12:00")
            phone.fail(TelegramProblem.refused(status: 403))
            try await ming.look(at: phone, "2026-01-06", "14:00")
            phone.recover()
            try await ming.look(at: phone, "2026-01-06", "14:05")
            #expect(phone.said.count == 2)
        }
    }

    // MARK: Together with the questions at mealtimes

    /// An answer to one brings the other. How lunch sat says nothing about dinner, but bread in that answer does.
    @Test
    func bothKindsInOneDay() async throws {
        try await withMing(atMealtimes: true) { ming, phone in
            for (date, answer) in [("2026-01-05", "sleepy"), ("2026-01-06", "sleepy, then bread")] {
                try await ming.look(at: phone, date, "12:30")
                #expect(try await ming.text("rice", date, "12:35") == "Lunch: rice")
                for clock in ["13:55", "14:00"] { try await ming.look(at: phone, date, clock) }
                #expect(try await ming.text(answer, date, "16:00") == "After lunch: \(answer)")
                try await ming.look(at: phone, date, "18:30")
            }
            let lunch = ["7: What did you have for lunch?", "7: How did lunch sit?"]
            // At 16:00 the bread was closer to dinner than to lunch.
            #expect(phone.said == lunch + ["7: What did you have for dinner?"] + lunch + ["7: How did dinner sit?"])
        }
    }

    /// Whoever writes nothing has no meal to ask about. On the day of "How did lunch sit?" they wrote something, so
    /// that isn't one of the three.
    @Test
    func threeDaysWithoutAWordOnlyStopTheOthers() async throws {
        try await withMing(atMealtimes: true) { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            try await ming.look(at: phone, "2026-01-05", "14:00")
            for date in ["2026-01-06", "2026-01-07", "2026-01-08"] { try await ming.look(at: phone, date, "12:30") }
            let lunch = "7: What did you have for lunch?"
            #expect(phone.said == ["7: How did lunch sit?", lunch, lunch, lunch])
            try await ming.look(at: phone, "2026-01-09", "12:30")
            #expect(phone.said.count == 5 && phone.said.last == "7: \(words.wentQuiet)")
            #expect(try await ming.change() == BotQuestions(atMealtimes: false, afterMeals: true))
            try await ming.write("rice", "2026-01-10", "12:00")
            for clock in ["12:30", "14:00"] { try await ming.look(at: phone, "2026-01-10", clock) }
            #expect(phone.said.count == 6 && phone.said.last == "7: How did lunch sit?")
        }
    }

    /// Under the question from noon there is still “I didn’t eat”. Claude never reads that, whatever the bot has asked
    /// since.
    @Test
    func theButtonStaysWithItsQuestion() async throws {
        try await withMing(atMealtimes: true) { ming, phone in
            try await ming.look(at: phone, "2026-01-05", "12:30")
            try await ming.write("rice", "2026-01-05", "12:40")
            try await ming.look(at: phone, "2026-01-05", "14:40")
            #expect(phone.said.count == 2)
            let entry = ChatEntry(
                words: words.noMeal, chat: 7, key: "no lunch", isNoMeal: true,
                question: BotPrompt(meal: .lunch, day: "2026-01-05"))
            let saved = try await ming.diary.save(entry, at: WeekTests.Ming.now("2026-01-05", "14:45"))
            guard case .new(_, isSorted: true) = saved else { return #expect(Bool(false)) }
            #expect(try await ming.entries("2026-01-05") == ["12:00 I didn’t eat", "12:40 rice"])
        }
    }

    // MARK: The answer

    /// Even when they have eaten something since. It stands at the time they wrote it.
    @Test
    func itBelongsToTheMealItIsAbout() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            try await ming.write("bread", "2026-01-05", "13:30")
            try await ming.look(at: phone, "2026-01-05", "14:00")
            #expect(try await ming.text("sleepy and heavy", "2026-01-05", "14:20") == "After lunch: sleepy and heavy")
            #expect(try await ming.text("sleepy", "2026-01-05", "14:30") == "sleepy", "The second is an entry")
            #expect(
                try await ming.feelings() == [
                    "14:20 sleepy, after rice", "14:20 heavy, after rice", "14:30 sleepy, after bread",
                ])

            // It stays there when they change the words, and Claude reads them again.
            let now = try WeekTests.Ming.now("2026-01-05", "15:00")
            let day = try await ming.diary.oneDay("2026-01-05", in: ming.browser, at: now)?.days.first
            let entry = try #require(day?.entries.first { $0.words == "sleepy and heavy" }?.id)
            let change = EntryChange(words: "heavy")
            #expect(try await ming.diary.edit(entry, making: change, in: ming.browser, at: now) == false)
            #expect(try await ming.sort(entry, "2026-01-05", "15:01") == "After lunch: heavy")
            #expect(try await ming.feelings() == ["14:20 heavy, after rice", "14:30 sleepy, after bread"])
        }
    }

    @Test
    func itIsTheFirstThingWithinTwoHoursOrAReply() async throws {
        try await withMing { ming, phone in
            for date in ["2026-01-05", "2026-01-06"] {
                try await ming.write("rice", date, "12:00")
                try await ming.look(at: phone, date, "14:00")
            }
            #expect(try await ming.text("heavy", "2026-01-06", "16:01") == "heavy")
            #expect(try await ming.text("heavy", "2026-01-06", "21:00", repliesTo: 2) == "After lunch: heavy")
            #expect(try await ming.feelings() == ["16:01 heavy", "21:00 heavy, after rice"])
        }
    }

    /// What they ate since then is about now, and not about lunch.
    @Test
    func aMealInTheAnswerIsANewOne() async throws {
        try await withMing { ming, phone in
            try await ming.write("rice", "2026-01-05", "12:00")
            try await ming.look(at: phone, "2026-01-05", "14:00")
            #expect(try await ming.text("bread", "2026-01-05", "14:20") == "After lunch: bread")
            #expect(try await ming.entries("2026-01-05") == ["12:00 rice", "14:20 bread"])
        }
    }
}

extension WeekTests.Ming {
    /// In the week from January 5, each with the meal it belongs to.
    fileprivate func feelings() async throws -> [String] {
        try await week()?.days.flatMap(\.entries).flatMap(\.feelings).map { feeling in
            "\(feeling.time) \(feeling.words)\(feeling.meal.map { ", after \($0.food)" } ?? "")"
        } ?? []
    }
}
