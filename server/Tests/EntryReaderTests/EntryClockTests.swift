import Foundation
import Testing

@testable import EntryReader

/// Each case has the words for people, and what Claude makes of them. The moments have their distance
/// to UTC written out, so that the tests don't work out time zones themselves.
@Suite
struct EntryClockTests {
    struct Case: Sendable, CustomTestStringConvertible {
        var words: String
        var written: String
        var time: EntryReading.Time
        var expected: String
        var testDescription: String { "\(words), written at \(written)" }

        init(_ words: String, _ written: String, _ time: EntryReading.Time, _ expected: String) {
            (self.words, self.written, self.time, self.expected) = (words, written, time, expected)
        }
    }

    // Saturday, 26 December 2026, in Toronto, where winter is five hours behind UTC.
    @Test(arguments: [
        // The clock alone: the last one that is over.
        Case("Dinner at 7", "2026-12-26T12:00:00-05:00", said("7:00", part: .dinner), "2026-12-25T19:00:00-05:00"),
        Case("Toast at 8", "2026-12-26T09:00:00-05:00", said("8:00"), "2026-12-26T08:00:00-05:00"),
        Case("Toast at 8", "2026-12-26T22:00:00-05:00", said("8:00"), "2026-12-26T20:00:00-05:00"),
        Case("Toast at 8", "2026-12-26T07:00:00-05:00", said("8:00"), "2026-12-25T20:00:00-05:00"),
        Case("Toast at 8 am", "2026-12-26T22:00:00-05:00", said("8:00", half: .am), "2026-12-26T08:00:00-05:00"),
        Case("Salad at noon", "2026-12-26T13:00:00-05:00", said("12:00", half: .pm), "2026-12-26T12:00:00-05:00"),
        Case("Salad at noon", "2026-12-26T10:00:00-05:00", said("12:00", half: .pm), "2026-12-25T12:00:00-05:00"),
        Case("Chips at midnight", "2026-12-26T09:00:00-05:00", said("12:00", half: .am), "2026-12-26T00:00:00-05:00"),
        Case("Ramen 19:30", "2026-12-26T21:00:00-05:00", said("19:30"), "2026-12-26T19:30:00-05:00"),
        // The part of the day decides between morning and evening.
        Case("Breakfast at 10", "2026-12-26T23:00:00-05:00", said("10:00", part: .breakfast), "2026-12-26T10:00:00-05:00"),
        Case("Lunch at 1", "2026-12-26T14:00:00-05:00", said("1:00", part: .lunch), "2026-12-26T13:00:00-05:00"),
        Case("Chips at 2 at night", "2026-12-26T16:00:00-05:00", said("2:00", part: .night), "2026-12-26T02:00:00-05:00"),
        // No clock: when people usually eat.
        Case("Lunch: ramen", "2026-12-26T13:30:00-05:00", said(part: .lunch), "2026-12-26T12:00:00-05:00"),
        Case("Lunch: ramen", "2026-12-26T11:30:00-05:00", said(part: .lunch), "2026-12-26T11:30:00-05:00"),
        Case("Lunch: ramen", "2026-12-26T08:00:00-05:00", said(part: .lunch), "2026-12-25T12:00:00-05:00"),
        Case("Tea this morning", "2026-12-26T13:00:00-05:00", said(day: .today, part: .morning), "2026-12-26T08:00:00-05:00"),
        Case("Tea this morning", "2026-12-26T07:00:00-05:00", said(day: .today, part: .morning), "2026-12-26T07:00:00-05:00"),
        Case("A snack", "2026-12-26T15:10:00-05:00", said(part: .snack), "2026-12-26T15:10:00-05:00"),
        Case("Toast", "2026-12-26T15:10:00-05:00", said(), "2026-12-26T15:10:00-05:00"),
        // Another day.
        Case("Pho last night", "2026-12-26T09:00:00-05:00", said(day: .yesterday, part: .night), "2026-12-25T21:00:00-05:00"),
        Case("Pho last night", "2026-12-26T00:30:00-05:00", said(day: .yesterday, part: .night), "2026-12-25T21:00:00-05:00"),
        Case("Chips at 1 last night", "2026-12-26T09:00:00-05:00", said("1:00", day: .yesterday, part: .night), "2026-12-26T01:00:00-05:00"),
        Case("Pizza yesterday", "2026-12-26T09:00:00-05:00", said(day: .yesterday), "2026-12-25T12:00:00-05:00"),
        Case("Cake on Monday", "2026-12-26T09:00:00-05:00", said(day: .other), "2026-12-26T09:00:00-05:00"),
        // Nonsense counts as nothing.
        Case("Toast at 25", "2026-12-26T09:00:00-05:00", said("25:00"), "2026-12-26T09:00:00-05:00"),
    ])
    func aTimeIsNeverInTheFuture(_ test: Case) throws {
        try check(test, in: "America/Toronto")
    }

    @Test(arguments: [
        // In Toronto the clocks go back on 1 November 2026 and forward on 14 March 2027, both at 2:00.
        ("America/Toronto", Case("Dinner at 7", "2026-11-01T12:00:00-05:00", said("7:00", part: .dinner), "2026-10-31T19:00:00-04:00")),
        ("America/Toronto", Case("Dinner at 7", "2027-03-14T12:00:00-04:00", said("7:00", part: .dinner), "2027-03-13T19:00:00-05:00")),
        ("America/Toronto", Case("Tea at 2:30 am", "2027-03-14T12:00:00-04:00", said("2:30", half: .am), "2027-03-14T03:00:00-04:00")),
        // The same moment, somewhere else. In Los Angeles it is still the evening before.
        ("America/Toronto", Case("Lunch: ramen", "2026-12-26T01:00:00-05:00", said(part: .lunch), "2026-12-25T12:00:00-05:00")),
        ("America/Los_Angeles", Case("Lunch: ramen", "2026-12-26T01:00:00-05:00", said(part: .lunch), "2026-12-25T12:00:00-08:00")),
        ("Asia/Tokyo", Case("Lunch: ramen", "2026-12-26T01:00:00-05:00", said(part: .lunch), "2026-12-26T12:00:00+09:00")),
    ])
    func timeZonesAndTheirChangesCount(zone: String, _ test: Case) throws {
        try check(test, in: zone)
    }

    /// People tell their day in order. Only the last time is the last one that is over.
    @Test(arguments: [
        ("2026-12-26T21:00:00-05:00", [said("8:00"), said("12:00", half: .pm)], ["2026-12-26T08:00:00-05:00", "2026-12-26T12:00:00-05:00"]),
        ("2026-12-26T21:00:00-05:00", [said("8:00", day: .today), said("1:00"), said("7:00")], ["2026-12-26T08:00:00-05:00", "2026-12-26T13:00:00-05:00", "2026-12-26T19:00:00-05:00"]),
        ("2026-12-26T22:30:00-05:00", [said("8:00"), said("10:00")], ["2026-12-26T20:00:00-05:00", "2026-12-26T22:00:00-05:00"]),
        // "Toast at 8, pizza last night", and "toast at 8, now tea".
        ("2026-12-26T09:00:00-05:00", [said("8:00"), said(day: .yesterday, part: .night)], ["2026-12-26T08:00:00-05:00", "2026-12-25T21:00:00-05:00"]),
        ("2026-12-26T09:00:00-05:00", [said("8:00"), said()], ["2026-12-26T08:00:00-05:00", "2026-12-26T09:00:00-05:00"]),
    ])
    func oneMealAfterTheOther(written: String, meals: [EntryReading.Time], expected: [String]) throws {
        let clock = try clock(written)
        #expect(try clock.moments(of: meals.map { ($0, []) }) == expected.map(moment))
    }

    /// Whichever of the two comes first, and in whichever order they are told.
    @Test(arguments: [
        ("Toast at 8, starving by 10", "2026-12-26T21:00:00-05:00", "8:00", "10:00", "2026-12-26T08:00:00-05:00", "2026-12-26T10:00:00-05:00"),
        ("Toast at 8, starving by 10", "2026-12-26T22:30:00-05:00", "8:00", "10:00", "2026-12-26T20:00:00-05:00", "2026-12-26T22:00:00-05:00"),
        ("Toast at 11, starving by 1", "2026-12-26T14:00:00-05:00", "11:00", "1:00", "2026-12-26T11:00:00-05:00", "2026-12-26T13:00:00-05:00"),
        ("Woke up starving at 7, toast at 8", "2026-12-26T09:00:00-05:00", "8:00", "7:00", "2026-12-26T08:00:00-05:00", "2026-12-26T07:00:00-05:00"),
        ("Pizza at 11, still full at 1", "2026-12-26T02:00:00-05:00", "11:00", "1:00", "2026-12-25T23:00:00-05:00", "2026-12-26T01:00:00-05:00"),
    ])
    func aFeelingIsCloseToItsMeal(
        words: String, written: String, meal: String, feeling: String, eatenAt: String, feltAt: String
    ) throws {
        let clock = try clock(written)
        let eaten = clock.moments(of: [(said(meal), [said(feeling)])])
        #expect(try eaten == [moment(eatenAt)])
        #expect(try clock.moment(of: said(feeling), near: eaten[0]) == moment(feltAt))
    }

    @Test
    func theirOwnMealtimesCount() throws {
        var nightShift = Mealtimes()
        nightShift.breakfast = 17 * 60
        let clock = EntryClock(
            writtenAt: try moment("2026-12-26T20:00:00-05:00"),
            timeZone: try #require(TimeZone(identifier: "America/Toronto")), mealtimes: nightShift)
        #expect(try clock.moment(of: said(part: .breakfast)) == moment("2026-12-26T17:00:00-05:00"))
        #expect(try clock.moment(of: said("6:00", part: .breakfast)) == moment("2026-12-26T18:00:00-05:00"))
    }

    private func check(_ test: Case, in zone: String) throws {
        let timeZone = try #require(TimeZone(identifier: zone))
        let clock = EntryClock(writtenAt: try moment(test.written), timeZone: timeZone)
        #expect(try clock.moment(of: test.time) == moment(test.expected))
        #expect(try clock.moments(of: [(test.time, [])]) == [moment(test.expected)])
    }

    private func clock(_ written: String) throws -> EntryClock {
        EntryClock(writtenAt: try moment(written), timeZone: try #require(TimeZone(identifier: "America/Toronto")))
    }
}

/// What Claude hands back about a time. Whatever is left out wasn't said.
func said(
    _ clock: String = "", day: EntryReading.Time.Day = .notSaid,
    part: EntryReading.Time.Part = .notSaid, half: EntryReading.Time.Half = .notSaid
) -> EntryReading.Time {
    EntryReading.Time(day: day, clock: clock, half: half, part: part)
}

func moment(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
}
