import API
import Foundation

/// Writing an entry, and the days it ends up on. Never log or answer with what someone wrote,
/// except to the browser that opened the diary.
extension Handlers {
    /// Only saves the words. Claude, meals and badges come later.
    func writeEntry(_ input: Operations.WriteEntry.Input) async throws -> Operations.WriteEntry.Output {
        switch input.body {
        case .json(let new):
            guard let id = UUID(uuidString: new.id), new.words.contains(where: { !$0.isWhitespace }) else {
                return .badRequest
            }
            guard new.words.utf16.count <= Entry.longest else {
                return refusal(.tooLong)
            }
            var tickedIn: TimeZone?
            if let start = new.start, start.adult, start.ai {
                // A browser that doesn't know where it is says "Etc/Unknown".
                let known = start.timeZone == "Etc/Unknown" ? nil : TimeZone(identifier: start.timeZone)
                tickedIn = known ?? .gmt
            }
            let writing = Writing(
                id: id,
                words: new.words,
                browser: Visitor.browser,
                invite: Visitor.invite,
                tickedIn: tickedIn
            )
            switch try await diary.save(writing, at: .now) {
            case .written(let trial, let newBrowser):
                let cookie = newBrowser.map { sessionCookie($0, siteAddress: siteAddress).description }
                let answer = Components.Schemas.WrittenEntry(
                    left: trial.left,
                    keptUntil: trial.keptUntil,
                    help: safety.message(for: new.words)
                )
                return .ok(.init(headers: .init(setCookie: cookie), body: .json(answer)))
            case .refused(let why):
                return refusal(why)
            case .idIsTaken:
                return .badRequest
            }
        }
    }

    private func refusal(_ why: Components.Schemas.RefusalReason) -> Operations.WriteEntry.Output {
        let body = Components.Schemas.Refusal(why: why)
        switch why {
        case .noInvite, .seatTaken, .ticksMissing: return .forbidden(.init(body: .json(body)))
        case .trialFull: return .conflict(.init(body: .json(body)))
        case .tooLong: return .unprocessableContent(.init(body: .json(body)))
        }
    }

    func getDays(_ input: Operations.GetDays.Input) async throws -> Operations.GetDays.Output {
        guard let browser = Visitor.browser, let days = try await diary.days(in: browser, at: .now) else {
            return .notFound
        }
        let answer = days.map { day in
            Components.Schemas.Day(
                date: day.date,
                entries: day.entries.map { .init(id: $0.id.uuidString, words: $0.words, time: $0.time) }
            )
        }
        return .ok(.init(body: .json(answer)))
    }
}
