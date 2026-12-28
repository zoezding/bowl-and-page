import API
import Foundation
import Synchronization

/// Writing an entry, and the days it ends up on. Never log or answer with what someone wrote,
/// except to the browser that opened the diary.
extension Handlers {
    /// Saves the words first and lets Claude sort them second. What isn't for the diary is deleted
    /// again and gets a fixed reply. Badges come later.
    func writeEntry(_ input: Operations.WriteEntry.Input) async throws -> Operations.WriteEntry.Output {
        switch input.body {
        case .json(let new):
            guard let id = UUID(uuidString: new.id), new.words.contains(where: { !$0.isWhitespace }) else {
                return .badRequest
            }
            guard new.words.utf16.count <= Entry.longest else {
                return refusal(.tooLong)
            }
            let visitor = Visitor.current
            let writing = Writing(
                id: id,
                words: new.words,
                browser: visitor.browser,
                invite: visitor.invite,
                tickedIn: tickedIn(new.start),
                saveAs: new.saveAs,
                mayStart: { [newTrials] in newTrials.letIn(from: visitor.address) }
            )
            switch try await diary.save(writing, at: .now) {
            case .written(let trial, let newBrowser, let isSorted, let satDown):
                Visitor.current.newBrowser.token = newBrowser
                if let satDown { tellZoe("\(satDown) sat down.") }
                var written = Components.Schemas.WrittenEntry(left: trial?.left, keptUntil: trial?.keptUntil)
                var result = EntrySorter.Result.saved
                if !isSorted {
                    // Nobody who may be in danger waits for Claude.
                    let isUrgent = safety.look(at: new.words) != .allClear
                    let hasToStay = isUrgent || new.saveAs != nil
                    result = await sort(id, within: isUrgent ? .zero : patience, hasToStay: hasToStay)
                }
                switch result {
                case .saved:
                    return .ok(.init(body: .json(written)))
                case .notSaved(let reading):
                    written.left = written.left.map { $0 + 1 }
                    written.notSaved = replies.answer(to: reading)
                    return .ok(.init(body: .json(written)))
                case .waits:
                    return .accepted(.init(body: .json(written)))
                }
            case .refused(let why):
                return refusal(why)
            case .idIsTaken:
                return .badRequest
            }
        }
    }

    /// Lets Claude sort an entry, and waits for the result until `limit`.
    func sort(_ id: UUID, within limit: Duration, hasToStay: Bool) async -> EntrySorter.Result {
        let fate = Fate()
        if hasToStay { _ = fate.keep() }
        let work = Task { [sortEntry] in await sortEntry(id, { fate.delete() }) }
        if let result = await answer(within: limit, from: work) { return result }
        // If it is just being deleted, the result is only a moment away.
        return fate.keep() ? .waits : await work.value
    }

    /// Where their browser is, once both boxes are ticked. When the site is open to everyone, they also say that they
    /// live in one of our countries. Nobody needs to know in which one, so it goes no further than this.
    func tickedIn(_ start: Components.Schemas.Start?) -> TimeZone? {
        guard let start, start.adult, start.ai, !isOpen || start.livesIn != nil else { return nil }
        return timeZone(ofBrowser: start.timeZone)
    }

    private func refusal(_ why: Components.Schemas.RefusalReason) -> Operations.WriteEntry.Output {
        let body = Components.Schemas.Refusal(why: why)
        switch why {
        case .noInvite, .seatTaken, .ticksMissing: return .forbidden(.init(body: .json(body)))
        case .trialFull, .fullToday: return .conflict(.init(body: .json(body)))
        case .tooLong: return .unprocessableContent(.init(body: .json(body)))
        }
    }

    func undoEntry(_ input: Operations.UndoEntry.Input) async throws -> Operations.UndoEntry.Output {
        guard let id = UUID(uuidString: input.path.id), let browser = Visitor.current.browser,
            try await diary.undo(id, in: browser, at: .now)
        else {
            return .notFound
        }
        return .noContent
    }

    func editEntry(_ input: Operations.EditEntry.Input) async throws -> Operations.EditEntry.Output {
        guard case .json(let body) = input.body, let change = EntryChange(body) else { return .badRequest }
        guard (change.words ?? "").utf16.count <= Entry.longest else { return .unprocessableContent }
        guard let id = UUID(uuidString: input.path.id), let browser = Visitor.current.browser,
            let isSorted = try await diary.edit(id, making: change, in: browser, at: .now)
        else {
            return .notFound
        }
        if !isSorted {
            let isUrgent = safety.look(at: change.words ?? "") != .allClear
            // It was saved before, so it stays.
            _ = await sort(id, within: isUrgent ? .zero : patience, hasToStay: true)
        }
        return .noContent
    }

    func getDays(_ input: Operations.GetDays.Input) async throws -> Operations.GetDays.Output {
        guard let browser = Visitor.current.browser, let latest = try await diary.days(in: browser, at: .now)
        else {
            return .notFound
        }
        var answer = latest.days.map { shown($0, in: latest) }
        if latest.areBadgesStopped {
            answer[0].stopped = safety.message(for: .restricting, isMember: latest.isMember)
        }
        if let monday = latest.weekInToday, let week = try await diary.week(with: monday, in: browser, at: .now) {
            // An entry that is gone can take the question with it.
            answer[0].kept = shown(week).notice.map { .init(question: $0.question, week: monday) }
        }
        return .ok(.init(body: .json(answer)))
    }

    func getDay(_ input: Operations.GetDay.Input) async throws -> Operations.GetDay.Output {
        let date = input.path.date
        guard moment(on: date, at: 0, in: .gmt) != nil, let browser = Visitor.current.browser,
            let found = try await diary.oneDay(date, in: browser, at: .now), let day = found.days.first
        else {
            return .notFound
        }
        return .ok(.init(body: .json(shown(day, in: found))))
    }

    private func shown(_ day: Day, in latest: LatestDays) -> Components.Schemas.Day {
        .init(date: day.date, entries: day.entries.map { shown($0, in: latest) }, isFirst: day.isFirst ? true : nil)
    }

    func shown(_ entry: Entry, in latest: LatestDays) -> Components.Schemas.Entry {
        let drawings = questions.table.drawings(of: entry.foods)
        var shown = Components.Schemas.Entry(
            // As the browser wrote it.
            id: entry.id.uuidString.lowercased(), words: entry.words, state: entry.state,
            time: entry.time,
            help: help(for: entry, in: latest),
            isVague: entry.isVague ? true : nil,
            foods: drawings.isEmpty ? nil : drawings
        )
        guard !latest.areBadgesStopped else { return shown }
        if entry.mentionsHealth, entry.isFromToday, shown.help == nil { shown.askADoctor = safety.aboutAHealthNote }
        shown.badge = entry.badge.flatMap { asked($0, healthNotes: latest.healthNotes) }
        shown.newFood = book.foods.first { $0.id == entry.newFood }
            .map { .init(id: $0.id, name: $0.name, fact: $0.fact) }
        shown.more = entry.moreToLearn == 0 ? nil : entry.moreToLearn
        guard entry.badge == nil, entry.newFood == nil, entry.state == .sorted, entry.safety == .allClear
        else { return shown }
        // The others wait on the cover.
        shown.hidden = entry.hidden.flatMap(book.hiddenBadge)
        // For a vague one, the page asks what was in it.
        if shown.hidden == nil, !entry.isVague, !entry.isNoMeal { shown.next = nextPage(without: latest.coloured) }
        return shown
    }

    private func nextPage(without coloured: Set<String>) -> Components.Schemas.NextPage? {
        guard let id = book.nextSection(without: coloured), let section = book.section(id) else { return nil }
        return .init(id: id, name: section.name, summary: section.lesson.summary)
    }

    /// The message for something serious, on the day it came.
    private func help(for entry: Entry, in latest: LatestDays) -> String? {
        let found = safety.look(at: entry.words, after: entry.safety)
        // They turned badges back on since, so the message that stopped them is over.
        let isOver = found == .restricting && !latest.areBadgesStopped
        return entry.isFromToday && !isOver ? safety.message(for: found, isMember: latest.isMember) : nil
    }
}

extension EntryChange {
    /// Nil when it makes no sense.
    init?(_ body: Components.Schemas.EntryChange) {
        if let words = body.words, !words.contains(where: { !$0.isWhitespace }) { return nil }
        words = body.words
        if let time = body.time {
            guard let minutes = minutes(onTheClock: time.clock), moment(on: time.day, at: minutes, in: .gmt) != nil
            else { return nil }
            self.time = Time(day: time.day, minutes: minutes)
        }
    }
}

/// Whether an entry stays. Only the first word counts, so once they hear that it's saved, it is.
private final class Fate: Sendable {
    private enum State { case open, stays, goes }
    private let state = Mutex(State.open)

    /// False when it is being deleted.
    func keep() -> Bool { settle(as: .stays) }

    /// False when they heard that it's saved.
    func delete() -> Bool { settle(as: .goes) }

    private func settle(as choice: State) -> Bool {
        state.withLock { state in
            if state == .open { state = choice }
            return state == choice
        }
    }
}
