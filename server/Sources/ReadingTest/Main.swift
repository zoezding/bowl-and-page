import Configuration
import EntryReader
import Foundation

/// Sends the made-up entries to Claude and writes down how well it read them.
///
///     swift run --package-path server reading-test
///
/// Run it from the top folder. `server/TestData/README.md` says how to set it up.
@main
struct Main {
    static func main() async throws {
        let config = try await ConfigReader(providers: [
            EnvironmentVariablesProvider(),
            EnvironmentVariablesProvider(environmentFilePath: ".env", allowMissing: true),
        ])
        let apiKey = config.string(forKey: "anthropic.api.key", isSecret: true, default: "")
        guard !apiKey.isEmpty else {
            print("Set ANTHROPIC_API_KEY first. Nothing was sent.")
            exit(1)
        }
        let model = config.string(forKey: "reading.model", default: "claude-haiku-5-5")
        let runs = config.int(forKey: "reading.runs", default: 10)

        let entries = try load([ExpectedReading].self, from: "server/TestData/entries.json")
        let reader = ClaudeEntryReader(
            apiKey: apiKey,
            model: model,
            foods: try load([KnownFood].self, from: "content/foods.json"),
            sections: try load([Badge].self, from: "content/badges/badges.json").filter { $0.kind == "knowledge" }.map(\.id),
            cachesInstructions: true
        )

        print("Reading \(entries.count) entries \(runs) times each with \(model).")
        let results = await readAll(entries, runs: runs, with: reader)
        let report = Report(model: model, runs: runs, entries: entries, results: results)

        let path = "server/TestData/reading-report-\(model).md"
        try report.markdown(date: today()).write(toFile: path, atomically: true, encoding: .utf8)
        print(report.summary)
        print("The whole report is in \(path)")
    }

    private struct Badge: Decodable {
        var id: String
        var kind: String
    }

    private static func load<Value: Decodable>(_ type: Value.Type, from path: String) throws -> Value {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(type, from: Data(contentsOf: URL(filePath: path)))
    }

    private static func today() -> String {
        Date.now.formatted(.iso8601.year().month().day())
    }
}

/// What came of reading one entry once.
struct RunResult: Sendable {
    var entry: Int
    /// Nil when Claude gave no usable answer. Then `mistakes` says why.
    var measured: MeasuredReading?
    var mistakes: [String]
}

/// Twenty requests at a time: quick enough, and far below the rate limit.
private func readAll(
    _ entries: [ExpectedReading], runs: Int, with reader: ClaudeEntryReader
) async -> [RunResult] {
    var waiting = (0..<runs).flatMap { _ in entries.indices }.makeIterator()
    var results: [RunResult] = []

    // Claude remembers the instructions once it starts to answer. So the first
    // request goes alone, or the first twenty would all pay for them.
    if let first = waiting.next() {
        results.append(await readOnce(first, entries[first], with: reader))
    }

    await withTaskGroup(of: RunResult.self) { group in
        func startNext() {
            guard let index = waiting.next() else { return }
            group.addTask { await readOnce(index, entries[index], with: reader) }
        }
        for _ in 1...20 { startNext() }
        for await result in group {
            results.append(result)
            if results.count.isMultiple(of: 200) { print("\(results.count) done") }
            startNext()
        }
    }
    return results
}

private func readOnce(
    _ index: Int, _ entry: ExpectedReading, with reader: ClaudeEntryReader
) async -> RunResult {
    var triesLeft = 3
    while true {
        do {
            let measured = try await reader.readAndMeasure(entry.text)
            return RunResult(entry: index, measured: measured, mistakes: entry.mistakes(in: measured.reading))
        } catch {
            // Anything that isn't Claude's own answer is a network problem.
            let isWorthRetrying = (error as? ReadingError)?.isWorthRetrying ?? true
            guard isWorthRetrying, triesLeft > 0 else {
                return RunResult(entry: index, measured: nil, mistakes: ["\(error)"])
            }
            try? await Task.sleep(for: .seconds(4 - triesLeft))
            triesLeft -= 1
        }
    }
}
