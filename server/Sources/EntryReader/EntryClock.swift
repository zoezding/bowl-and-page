import Foundation

/// When someone usually eats, in minutes after midnight.
public struct Mealtimes: Sendable {
    public var breakfast = 8 * 60
    public var lunch = 12 * 60
    public var dinner = 18 * 60

    public init() {}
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

    /// For times in the order someone told them. Written in the evening, "eggs at 8, ramen at noon"
    /// means the 8 o'clock before that noon. So this starts with the last one and goes back.
    func moments(of times: [EntryReading.Time]) -> [Date] {
        var moments: [Date] = []
        var next: (day: EntryReading.Time.Day, moment: Date)?
        for time in times.reversed() {
            // "Toast at 8, pizza last night" names two days, and then the order says nothing.
            let limit = if let next, next.day == time.day { next.moment } else { writtenAt }
            let moment = moment(of: time, noLaterThan: limit)
            if !time.saysNothing { next = (time.day, moment) }
            moments.append(moment)
        }
        return moments.reversed()
    }

    /// `limit` only decides between the morning and the evening.
    private func moment(of time: EntryReading.Time, noLaterThan limit: Date) -> Date {
        var times = timesOnTheClock(time)
        let usual = usualTime(of: time.part)
        if let usual {
            // "Dinner at 7" is 19:00, because that is closer to when people have dinner.
            times = [times.min { minutesApart($0, usual) < minutesApart($1, usual) } ?? usual]
        } else if times.isEmpty {
            guard time.day == .yesterday else { return writtenAt }
            times = [12 * 60]
        }

        let daysBack: [Int]
        switch time.day {
        case .notSaid:
            daysBack = [0, 1]
            // "Lunch", written at 11:30, is this lunch and not the one of yesterday.
            if time.clock.isEmpty, let usual {
                let wait = moment(daysBack: 0, usual).timeIntervalSince(writtenAt)
                if wait > 0, wait <= 3 * 60 * 60 { return writtenAt }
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
        return possible.filter { $0 <= latest }.max() ?? writtenAt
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

    /// Across midnight too: 23:00 and 1:00 are two hours apart.
    private func minutesApart(_ one: Int, _ other: Int) -> Int {
        let minutes = abs(one - other)
        return min(minutes, 24 * 60 - minutes)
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
