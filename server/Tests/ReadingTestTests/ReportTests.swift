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

    @Test
    func saysWhatWentWrongAndHowOften() {
        let text = report([(ExpectedReading(text: "Toast"), wrong: 3)]).markdown(date: "2026-12-25")
        #expect(text.contains("| Toast | 7 of 10 | egg is missing (3) |"))
    }
}
