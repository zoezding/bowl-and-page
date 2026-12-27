import API
import EntryReader
import Foundation
import OpenAPIRuntime

/// Settings, and the two ways to leave. All of it is only for someone who is signed in.
extension Handlers {
    func getSettings(_ input: Operations.GetSettings.Input) async throws -> Operations.GetSettings.Output {
        guard let settings = try await settings(changing: SettingsChange()) else { return .notFound }
        return .ok(.init(body: .json(settings)))
    }

    func changeSettings(
        _ input: Operations.ChangeSettings.Input
    ) async throws -> Operations.ChangeSettings.Output {
        guard case .json(let body) = input.body, let change = SettingsChange(body) else { return .badRequest }
        guard let settings = try await settings(changing: change) else { return .notFound }
        return .ok(.init(body: .json(settings)))
    }

    private func settings(changing change: SettingsChange) async throws -> Components.Schemas.Settings? {
        guard let browser = Visitor.current.browser else { return nil }
        return try await diary.settings(in: browser, changing: change, at: .now).map { settings in
            .init(
                email: settings.email, entries: settings.entries, timeZone: settings.timeZone?.identifier,
                mealtimes: .init(settings.mealtimes),
                // Always in the same order.
                remembered: Components.Schemas.HealthNote.allCases.filter { note in
                    settings.healthNotes.contains { $0.rawValue == note.rawValue }
                },
                pausedSince: settings.badgesStoppedAt
            )
        }
    }

    func exportEverything(
        _ input: Operations.ExportEverything.Input
    ) async throws -> Operations.ExportEverything.Output {
        guard let browser = Visitor.current.browser, let file = try await diary.everything(in: browser, at: .now)
        else {
            return .notFound
        }
        return .ok(.init(body: .binary(HTTPBody(file))))
    }

    func deleteAccount(
        _ input: Operations.DeleteAccount.Input
    ) async throws -> Operations.DeleteAccount.Output {
        guard let browser = Visitor.current.browser, try await diary.deleteAccount(in: browser, at: .now) else {
            return .notFound
        }
        return .noContent
    }
}

extension SettingsChange {
    /// Nil when one of the values makes no sense.
    init?(_ body: Components.Schemas.SettingsChange) {
        if let name = body.timeZone {
            guard let timeZone = TimeZone(identifier: name) else { return nil }
            self.timeZone = timeZone
        }
        if let times = body.mealtimes {
            guard let mealtimes = Mealtimes(times) else { return nil }
            self.mealtimes = mealtimes
        }
        forget = body.forget.flatMap { EntryReading.HealthNote(rawValue: $0.rawValue) }
        if body.badgesOn == true {
            badges = .turnOn
        } else if let since = body.pausedSince {
            badges = .stopAgain(since: since)
        }
    }
}

extension Mealtimes {
    /// The three in `users`, as minutes after midnight.
    static let columns = ["breakfast", "lunch", "dinner"]
        .map { "(extract(epoch FROM \($0)) / 60)::bigint" }
        .joined(separator: ", ")

    /// From times such as "08:00".
    init?(_ times: Components.Schemas.Mealtimes) {
        func minutes(_ time: String) -> Int? {
            guard let match = time.wholeMatch(of: /([01][0-9]|2[0-3]):([0-5][0-9])/),
                let hour = Int(match.1), let minute = Int(match.2)
            else { return nil }
            return hour * 60 + minute
        }
        guard let breakfast = minutes(times.breakfast), let lunch = minutes(times.lunch),
            let dinner = minutes(times.dinner)
        else { return nil }
        self.init(breakfast: breakfast, lunch: lunch, dinner: dinner)
    }
}

extension Components.Schemas.Mealtimes {
    init(_ mealtimes: Mealtimes) {
        func time(_ minutes: Int) -> String {
            String(format: "%02d:%02d", minutes / 60, minutes % 60)
        }
        self.init(
            breakfast: time(mealtimes.breakfast), lunch: time(mealtimes.lunch), dinner: time(mealtimes.dinner)
        )
    }
}
