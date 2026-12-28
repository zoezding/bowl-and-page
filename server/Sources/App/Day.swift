import Foundation

/// The calendar day of a moment in a time zone, such as "2026-12-24".
///
/// PostgreSQL gets it as text and turns it into a date. PostgresNIO would send a `Date` as a moment,
/// and that can be a day off.
func day(of moment: Date, in timeZone: TimeZone) -> String {
    moment.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
}

/// Where a browser says it is, such as "America/Toronto". One that doesn't know says "Etc/Unknown".
func timeZone(ofBrowser name: String?) -> TimeZone {
    guard let name, name != "Etc/Unknown" else { return .gmt }
    return TimeZone(identifier: name) ?? .gmt
}

/// The moment when a clock there shows this many minutes after midnight, on a day such as "2026-12-24".
/// When that isn't over yet, it's the day before. Nil when there is no such day.
func moment(
    on day: String, at minutes: Int, in timeZone: TimeZone, noLaterThan limit: Date = .distantFuture
) -> Date? {
    let format = Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
    guard let start = try? Date(day, strategy: format), start.formatted(format) == day else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return [0, -1].lazy
        .compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        .compactMap { calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: $0) }
        .first { $0 <= limit }
}

/// All seven days of the week that has this day, Monday first. Nil when there is no such day.
func daysOfWeek(with date: String) -> [String]? {
    // In GMT, every day has 24 hours.
    guard let noon = moment(on: date, at: 12 * 60, in: .gmt) else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    // Sunday is 1 here.
    let sinceMonday = (calendar.component(.weekday, from: noon) + 5) % 7
    return (0..<7).map { place in
        day(of: noon.addingTimeInterval(Double(place - sinceMonday) * 24 * 60 * 60), in: .gmt)
    }
}

/// "09:05" as minutes after midnight. Nil when no clock shows this.
func minutes(onTheClock time: String) -> Int? {
    guard let match = time.wholeMatch(of: /([01][0-9]|2[0-3]):([0-5][0-9])/),
        let hour = Int(match.1), let minute = Int(match.2)
    else { return nil }
    return hour * 60 + minute
}

/// What the clock shows there, in minutes after midnight.
func minutes(of moment: Date, in timeZone: TimeZone) -> Int {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.component(.hour, from: moment) * 60 + calendar.component(.minute, from: moment)
}

/// The time on the clock there, such as "9:05".
func time(of moment: Date, in timeZone: TimeZone) -> String {
    let (hour, minute) = minutes(of: moment, in: timeZone).quotientAndRemainder(dividingBy: 60)
    return "\(hour):\(minute < 10 ? "0" : "")\(minute)"
}
