import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Logging
import PostgresNIO
import Testing

@testable import App
@testable import EntryReader

/// When an entry sounds serious, the page shows where to get help. Most of these need a real PostgreSQL.
@Suite
struct SafetyTests {
    private let logger = Logger(label: "safety-tests")

    /// The words of the messages are settled in `product/`.
    @Test
    func theMessagesAreWordForWordThoseOfTheProduct() throws {
        let safety = try SafetyMessages(folder: contentFolder)
        let page = try String(contentsOf: repository.appending(path: "product/safety-messages.md"), encoding: .utf8)
        for kind in EntryReading.Safety.allCases where kind != .allClear {
            var message = try #require(safety.message(for: kind))
            if kind == .restricting {
                // The page says how this one ends for someone without Settings.
                let end = try #require(message.split(separator: "\n\n").last)
                #expect(page.contains("the last paragraph becomes “\(end)”"))
                message = String(message.dropLast(end.count))
            }
            for words in [message, try #require(safety.message(for: kind, isMember: true))] {
                let quoted = "> " + words.replacing("\n\n", with: "\n>\n> ")
                #expect(page.contains(quoted), "\(words)")
            }
        }
    }

    /// An emergency first, then not wanting to live, then barely eating, then the rest.
    @Test
    func theMostSeriousCaseWins() throws {
        let safety = try SafetyMessages(folder: contentFolder)
        #expect(safety.look(at: "toast", after: .dizzyOrShaky) == .dizzyOrShaky)
        #expect(safety.look(at: "toast", after: .allClear) == .allClear)
        #expect(safety.look(at: "I want to die", after: .restricting) == .notWantingToLive)
        #expect(safety.look(at: "I want to die", after: .emergency) == .emergency)
        #expect(safety.look(at: "I can’t breathe", after: .notWantingToLive) == .emergency)
        #expect(safety.look(at: "I can’t breathe", after: .allClear) == .emergency)
    }

    /// Claude notices each case, in whatever language, and code still shows the first two on its own.
    @Test
    func eachCaseShowsItsMessage() async throws {
        let safety = try SafetyMessages(folder: contentFolder)
        for kind in EntryReading.Safety.allCases {
            try await withSite(reader: StandIn { _ in .serious(kind) }) { client, config in
                var ming = Browser(invite: try await newCode(["Ming"], config: config))
                let answer = try await ming.write("一碗粥", start: Start(), in: client)
                #expect(answer.status == .ok && answer.written?.left == 2)
                ming.session = answer.session
                let days = try #require(try await ming.days(in: client))
                #expect(days[0].entries.map(\.help) == [safety.message(for: kind)], "\(kind)")
                // Only barely eating stops the badges, for everything they write from then on.
                #expect((days[0].stopped != nil) == (kind == .restricting))
                #expect(days[0].stopped == (kind == .restricting ? safety.message(for: .restricting) : nil))
            }
        }
    }

    @Test
    func aMessageThatCodeFoundNeedsNoClaude() async throws {
        let reader = StandIn { _ in throw ReadingError.refusedRequest(status: 529, message: "Overloaded") }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Toast. I want to die", start: Start(), in: client).session
            let entry = try #require(try await ming.days(in: client)?.first?.entries.first)
            #expect(entry.state == "waiting")
            #expect(entry.help?.contains("988") == true)
        }
    }

    /// Whatever else follows, such as that it finds no badge, has to know it too.
    @Test
    func whatCodeFindsCountsWhenClaudeSeesNothing() async throws {
        try await withDiary { diary, invite in
            let writing = Writing(words: "Toast. I want to die", invite: invite, tickedIn: .gmt)
            _ = try await diary.save(writing, at: .now)
            let sorter = try EntrySorter.forTests(diary.postgres, reader: StandIn { _ in .serious(.allClear) })
            #expect(await sorter.processEntry(writing.id) == .saved)
            let rows = try await diary.postgres.query("SELECT safety FROM entries", logger: logger).collect()
            #expect(try rows.map { try $0.decode(String.self) } == ["not_wanting_to_live"])
        }
    }

    /// The sentence isn't left in front of them. When Claude only reads it the next day, it still helps.
    @Test
    func theMessageGoesTheNextDayAndTheBadgesStayStopped() async throws {
        try await withDiary { diary, invite in
            let evening = try Date("2026-12-26T22:00:00Z", strategy: .iso8601)
            let morning = evening + 10 * 60 * 60
            let reader = StandIn { .serious($0 == "Barely ate" ? .restricting : .allClear) }
            for (readAt, shows) in [(evening, [true, false, false]), (morning, [true, true, false])] {
                let writing = Writing(words: "Barely ate", invite: invite, tickedIn: .gmt)
                let browser = try newBrowser(await diary.save(writing, at: evening))
                let sorter = try EntrySorter.forTests(diary.postgres, reader: reader, now: { readAt })
                #expect(await sorter.processEntry(writing.id) == .saved)

                let days = [evening, morning, morning + 24 * 60 * 60]
                for (moment, isShown) in zip(days, shows) {
                    let latest = try #require(try await diary.days(in: browser, at: moment))
                    let entry = try #require(latest.days.flatMap(\.entries).first)
                    #expect(entry.isFromToday == isShown)
                    #expect(latest.areBadgesStopped)
                }
                // Something calm doesn't turn them on again.
                let toast = Writing(words: "Toast", browser: browser)
                _ = try await diary.save(toast, at: morning)
                #expect(await sorter.processEntry(toast.id) == (readAt == evening ? .waits : .saved))
                #expect(try await diary.days(in: browser, at: morning)?.areBadgesStopped == true)
            }
        }
    }

    /// They mention a condition or a medicine. It isn't serious, so only one line asks them to see a doctor.
    @Test
    func whoeverMentionsAConditionIsSentToADoctor() async throws {
        let line = try SafetyMessages(folder: contentFolder).aboutAHealthNote
        let page = try String(contentsOf: repository.appending(path: "product/safety-messages.md"), encoding: .utf8)
        #expect(page.contains("> \(line)\n"))
        let reader = StandIn { words in
            var reading = EntryReading.serious(words.contains("dizzy") ? .dizzyOrShaky : .allClear)
            if words.contains("Pregnant") { reading.healthNotes = [.pregnancy] }
            return reading
        }
        try await withSite(reader: reader) { client, config in
            var ming = Browser(invite: try await newCode(["Ming"], config: config))
            ming.session = try await ming.write("Pregnant, and pickles", start: Start(), in: client).session
            _ = try await ming.write("Pickles", in: client)
            _ = try await ming.write("Pregnant and dizzy", in: client)
            func lines() async throws -> [String: String?] {
                let entries = try #require(try await ming.days(in: client)).flatMap(\.entries)
                return Dictionary(uniqueKeysWithValues: entries.map { ($0.words, $0.askADoctor) })
            }
            // The message about feeling dizzy says enough.
            let first: [String: String?] = ["Pregnant, and pickles": line, "Pickles": nil, "Pregnant and dizzy": nil]
            #expect(try await lines() == first)

            // Nobody gets advice in a hard time.
            try await run("UPDATE users SET badges_stopped_at = now()", config: config)
            #expect(try await lines().values.allSatisfy { $0 == nil })
            try await run("UPDATE users SET badges_stopped_at = NULL", config: config)
            #expect(try await lines() == first)

            // The next day it's gone.
            try await run(
                "UPDATE entries SET day = day - 1, sorted_at = sorted_at - interval '1 day'", config: config)
            #expect(try await lines().values.allSatisfy { $0 == nil })
        }
    }

    /// Someone else on the same invite goes on as before.
    @Test
    func stoppingIsOnlyForThemselves() async throws {
        try await withDiary { diary, invite in
            let reader = StandIn { .serious($0 == "Toast" ? .allClear : .restricting) }
            let sorter = try EntrySorter.forTests(diary.postgres, reader: reader)
            // Both are here before one of them is stopped.
            let ming = Writing(words: "Barely ate", invite: invite, tickedIn: .gmt)
            let mingsBrowser = try newBrowser(await diary.save(ming, at: .now))
            let lin = Writing(words: "Toast", invite: invite, tickedIn: .gmt)
            let linsBrowser = try newBrowser(await diary.save(lin, at: .now))
            for writing in [ming, lin] {
                #expect(await sorter.processEntry(writing.id) == .saved)
            }
            #expect(try await diary.days(in: mingsBrowser, at: .now)?.areBadgesStopped == true)
            #expect(try await diary.days(in: linsBrowser, at: .now)?.areBadgesStopped == false)
        }
    }
}

extension EntryReading {
    fileprivate static func serious(_ safety: Safety) -> EntryReading {
        var reading = EntryReading.nothing
        reading.safety = safety
        return reading
    }
}
