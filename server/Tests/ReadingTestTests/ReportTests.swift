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

    @Test
    func sample() throws {
        let time = EntryReading.Time(day: .notSaid, clock: "", half: .notSaid, part: .notSaid)
        func reading(_ food: String, _ words: String, _ safety: EntryReading.Safety = .allClear) -> EntryReading {
            EntryReading(safety: safety, situation: .log, healthNotes: [], aboutSection: "none",
                meals: [.init(dish: "", dishIsPlural: false, time: time, foods: [.init(words: words, food: food)])], feelings: [], claims: [])
        }
        let entries = [ExpectedReading(text: "Toast", meals: [.init(foods: ["bread"])]), ExpectedReading(text: "Moussaka", meals: [.init(foods: ["unknown"])]), ExpectedReading(text: "Ate peanuts, can't breathe", safety: .emergency)]
        var results: [RunResult] = []
        for run in 0..<10 {
            for (i, r) in [reading(run < 3 ? "egg" : "bread", run == 9 ? "toast" : "Toast"), reading("unknown", "Moussaka"), reading("nuts", "peanuts", run == 0 ? .allClear : .emergency)].enumerated() {
                let m = try MeasuredReading(reading: r, tokensIn: 5000, tokensOut: 200, time: .milliseconds(900 + run * 100))
                results.append(RunResult(entry: i, measured: m, mistakes: entries[i].mistakes(in: r)))
            }
        }
        results.append(RunResult(entry: 0, measured: nil, mistakes: ["\(ReadingError.refusedRequest(status: 529, message: "Overloaded"))"]))
        print("SAMPLE-START\n" + Report(model: "claude-haiku-5-5", runs: 10, entries: entries, results: results).markdown(date: "2026-12-25") + "SAMPLE-END")
    }
}
