import Foundation

/// When someone usually eats, in minutes after midnight.
public struct Mealtimes: Equatable, Sendable {
    public enum Meal: String, CaseIterable, Sendable {
        case breakfast, lunch, dinner
    }

    public var breakfast = 8 * 60
    public var lunch = 12 * 60
    public var dinner = 18 * 60

    /// One that they never set is as usual.
    public init(breakfast: Int? = nil, lunch: Int? = nil, dinner: Int? = nil) {
        self.breakfast = breakfast ?? self.breakfast
        self.lunch = lunch ?? self.lunch
        self.dinner = dinner ?? self.dinner
    }

    public subscript(meal: Meal) -> Int {
        switch meal {
        case .breakfast: breakfast
        case .lunch: lunch
        case .dinner: dinner
        }
    }

    /// The meal they usually have closest to a time on the clock. Nil when all three are more than two hours away: then
    /// it was a snack. Week on paper has the same rule.
    public func meal(at minutes: Int) -> Meal? {
        func apart(_ meal: Meal) -> Int { minutesApart(self[meal], minutes) }
        return Meal.allCases.filter { apart($0) <= 2 * 60 }.min { apart($0) < apart($1) }
    }
}

/// Across midnight too: 23:00 and 1:00 are two hours apart.
private func minutesApart(_ one: Int, _ other: Int) -> Int {
    let minutes = abs(one - other)
    return min(minutes, 24 * 60 - minutes)
}

/// The meal our bot asked about, when an entry is the answer.
public struct AskedMeal: Equatable, Sendable {
    public var meal: Mealtimes.Meal
    /// The time they usually have it, on the day the question was about. After a meal, the time they had it.
    public var time: Date
    /// It asked how the meal sat, and not what it was.
    public var isAfter: Bool

    public init(_ meal: Mealtimes.Meal, at time: Date, isAfter: Bool = false) {
        self.meal = meal
        self.time = time
        self.isAfter = isAfter
    }

    /// What Claude reads. "Nothing" alone could be about anything, and "Lunch: nothing" can't.
    public func question(with answer: String) -> String {
        isAfter ? "After \(meal): \(answer)" : "\(meal.rawValue.capitalized): \(answer)"
    }

    /// "Ramen", or "ramen for lunch". When they name another time, that one counts.
    func isWhen(_ time: EntryReading.Time) -> Bool {
        time.day == .notSaid && time.clock.isEmpty && (time.part == .notSaid || isNamed(in: time))
    }

    /// Such as "lunch", and nothing else.
    func isNamed(in time: EntryReading.Time) -> Bool {
        time.day == .notSaid && time.clock.isEmpty && time.part.rawValue == meal.rawValue
    }
}

/// Turns "at 8" or "last night" into a moment, and never into one in the future.
struct EntryClock {
    private let writtenAt: Date
    private let mealtimes: Mealtimes
    private let calendar: Calendar

    init(writtenAt: Date, timeZone: TimeZone, mealtimes: Mealtimes = Mealtimes()) {
        self.writtenAt = writtenAt
        self.mealtimes = mealtimes
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.calendar = calendar
    }

    /// For meals in the order someone told them, each with the times of the feelings that belong to it.
    ///
    /// Written in the evening, "eggs at 8, ramen at noon" means the 8 o'clock before that noon. So this
    /// starts with the last meal and goes back.
    func moments(of meals: [(time: EntryReading.Time, feelings: [EntryReading.Time])]) -> [Date] {
        var moments: [Date] = []
        var next: (isYesterday: Bool, moment: Date)?
        for meal in meals.reversed() {
            // "Toast at 8, pizza last night" names two days, and then the order says nothing.
            let isYesterday = meal.time.day == .yesterday
            let limit = if let next, next.isYesterday == isYesterday { next.moment } else { writtenAt }
            let moment = moment(of: meal.time, feelings: meal.feelings, noLaterThan: limit)
            if !meal.time.saysNothing { next = (isYesterday, moment) }
            moments.append(moment)
        }
        return moments.reversed()
    }

    /// "Toast at 8, starving by 10" can be the morning or the evening. The two that lie closest
    /// together are meant, and if that fits twice, the later ones.
    private func moment(
        of meal: EntryReading.Time, feelings: [EntryReading.Time], noLaterThan limit: Date
    ) -> Date {
        var best = (moment: writtenAt, apart: TimeInterval.infinity)
        for possible in possibleMoments(of: meal, noLaterThan: limit) {
            let apart = feelings.reduce(0) { $0 + abs(moment(of: $1, near: possible).timeIntervalSince(possible)) }
            if apart < best.apart { best = (possible, apart) }
        }
        return best.moment
    }

    /// For a feeling that belongs to a meal. Without a time of its own it has the time of the meal.
    func moment(of feeling: EntryReading.Time, near meal: Date) -> Date {
        guard !feeling.saysNothing else { return meal }
        return possibleMoments(of: feeling, noLaterThan: writtenAt)
            .min { abs($0.timeIntervalSince(meal)) < abs($1.timeIntervalSince(meal)) } ?? writtenAt
    }

    /// For a feeling that stands alone: the last one that is over.
    func moment(of feeling: EntryReading.Time) -> Date {
        possibleMoments(of: feeling, noLaterThan: writtenAt)[0]
    }

    /// The latest first, and never none. `limit` only decides between the morning and the evening.
    private func possibleMoments(of time: EntryReading.Time, noLaterThan limit: Date) -> [Date] {
        var times = timesOnTheClock(time)
        let usual = usualTime(of: time.part)
        if let usual {
            // "Dinner at 7" is 19:00, because that is closer to when people have dinner.
            times = [times.min { minutesApart($0, usual) < minutesApart($1, usual) } ?? usual]
        } else if times.isEmpty {
            guard time.day == .yesterday else { return [writtenAt] }
            times = [12 * 60]
        }

        let daysBack: [Int]
        switch time.day {
        case .notSaid:
            daysBack = [0, 1]
            // "Lunch", written at 11:30, is this lunch and not the one of yesterday.
            if time.clock.isEmpty, let usual {
                let wait = moment(daysBack: 0, usual).timeIntervalSince(writtenAt)
                if wait > 0, wait <= 3 * 60 * 60 { return [writtenAt] }
            }
        case .yesterday:
            // One o'clock last night was already today.
            daysBack = time.part == .night && times[0] < 6 * 60 ? [0, 1] : [1]
        case .today, .other:
            // Claude doesn't say which other day it was, so it goes on the day it was written.
            daysBack = [0]
        }

        let latest = times.count > 1 ? limit : writtenAt
        let possible = daysBack.flatMap { day in times.map { moment(daysBack: day, $0) } }
            .filter { $0 <= latest }
            .sorted(by: >)
        return possible.isEmpty ? [writtenAt] : possible
    }

    /// In minutes after midnight. "8:00" can be two moments of a day, unless they said am or pm.
    private func timesOnTheClock(_ time: EntryReading.Time) -> [Int] {
        let numbers = time.clock.split(separator: ":").compactMap { Int($0) }
        guard numbers.count == 2, (0...23).contains(numbers[0]), (0...59).contains(numbers[1]) else { return [] }
        // Claude should use a 12-hour clock. If it says 19:30 anyway, there is only one.
        guard (1...12).contains(numbers[0]) else { return [numbers[0] * 60 + numbers[1]] }
        let morning = numbers[0] % 12 * 60 + numbers[1]
        switch time.half {
        case .am: return [morning]
        case .pm: return [morning + 12 * 60]
        case .notSaid: return [morning, morning + 12 * 60]
        }
    }

    /// Nil when the words name no part of the day. A snack can be at any time.
    private func usualTime(of part: EntryReading.Time.Part) -> Int? {
        switch part {
        case .breakfast: mealtimes.breakfast
        case .lunch: mealtimes.lunch
        case .dinner: mealtimes.dinner
        case .morning: 8 * 60
        case .afternoon: 15 * 60
        case .evening: 18 * 60
        case .night: 21 * 60
        case .snack, .notSaid: nil
        }
    }

    private func moment(daysBack: Int, _ minutes: Int) -> Date {
        let today = calendar.startOfDay(for: writtenAt)
        let day = calendar.date(byAdding: .day, value: -daysBack, to: today) ?? today
        // In the night when the clocks go forward, 2:30 isn't there. Then this takes the next time that is.
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) ?? day
    }
}

extension EntryReading.Time {
    /// Then it is about now, or about the meal it belongs to.
    var saysNothing: Bool {
        day == .notSaid && clock.isEmpty && (part == .notSaid || part == .snack)
    }
}
