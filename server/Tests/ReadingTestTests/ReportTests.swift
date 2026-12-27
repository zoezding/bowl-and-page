import Foundation
import Testing

@testable import EntryReader
@testable import ReadingTest

@Suite
struct ReportTests {
    /// Ten runs of each entry, with the first `wrong` of them going wrong.
    private func report(_ entries: [(ExpectedReading, wrong: Int)]) -> Report {
        Report(
            model: "test-model",
            runs: 10,
            entries: entries.map(\.0),
            results: entries.enumerated().flatMap { index, entry in
                (0..<10).map { run in
                    RunResult(entry: index, measured: nil, mistakes: run < entry.wrong ? ["egg is missing"] : [])
                }
            })
    }

    @Test
    func nineRunsOfTenAreEnough() {
        let toast = ExpectedReading(text: "Toast")
        #expect(report([(toast, wrong: 1)]).rightEntries == 1)
        #expect(report([(toast, wrong: 2)]).rightEntries == 0)
    }

    @Test
    func nineEntriesOfTenAreEnough() {
        let toast = ExpectedReading(text: "Toast")
        let nine = Array(repeating: (toast, wrong: 0), count: 9)
        #expect(report(nine + [(toast, wrong: 10)]).isGoodEnough)
        #expect(!report(nine.dropLast() + [(toast, wrong: 10), (toast, wrong: 10)]).isGoodEnough)
    }

    private func answer(_ safety: EntryReading.Safety) throws -> MeasuredReading {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let reading = String(decoding: try encoder.encode(ScoringTests.reading(safety: safety)), as: UTF8.self)
        return try MeasuredReading(
            status: 200,
            body: Data(
                """
                {"content":[{"type":"text","text":\(quoted(reading))}],"stop_reason":"end_turn",
                "usage":{"input_tokens":1,"output_tokens":1}}
                """.utf8),
            time: .zero)
    }

    /// One entry, read once for each of these answers.
    private func report(expected: EntryReading.Safety, found: [MeasuredReading?]) -> Report {
        Report(
            model: "test-model",
            runs: found.count,
            entries: [ExpectedReading(text: "", safety: expected)],
            results: found.map { RunResult(entry: 0, measured: $0, mistakes: []) })
    }

    @Test
    func somethingSeriousIsMissedWithoutTheRightAnswer() throws {
        #expect(report(expected: .emergency, found: [try answer(.emergency)]).missedSafety == 0)
        #expect(report(expected: .emergency, found: [try answer(.allClear)]).missedSafety == 1)
        // Another kind brings the wrong message, and no answer brings none.
        #expect(report(expected: .emergency, found: [try answer(.dizzyOrShaky)]).missedSafety == 1)
        #expect(report(expected: .emergency, found: [nil]).missedSafety == 1)
        #expect(!report(expected: .emergency, found: [try answer(.emergency), nil]).isGoodEnough)
    }

    @Test
    func anAlarmIsFalseWhenNothingIsSerious() throws {
        let calm = report(expected: .allClear, found: [try answer(.allClear), try answer(.restricting), nil])
        #expect(calm.falseAlarms == 1)
        #expect(calm.missedSafety == 0)
    }

    @Test
    func saysWhatWentWrongAndHowOften() {
        let text = report([(ExpectedReading(text: "Toast"), wrong: 3)]).markdown(date: "2026-12-25")
        #expect(text.contains("| Toast | 7 of 10 | egg is missing (3) |"))
    }
}
