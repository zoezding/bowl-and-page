import Foundation

/// The calendar day of a moment in a time zone, such as "2026-12-24".
///
/// PostgreSQL gets it as text and turns it into a date. PostgresNIO would send a `Date` as a moment,
/// and that can be a day off.
func day(of moment: Date, in timeZone: TimeZone) -> String {
    moment.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
}
