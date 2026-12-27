import API
import Foundation
import OpenAPIRuntime

/// Settings, and the two ways to leave. All of it is only for someone who is signed in.
extension Handlers {
    func getSettings(_ input: Operations.GetSettings.Input) async throws -> Operations.GetSettings.Output {
        guard let browser = Visitor.current.browser, let settings = try await diary.settings(in: browser, at: .now)
        else {
            return .notFound
        }
        return .ok(.init(body: .json(.init(email: settings.email, entries: settings.entries))))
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
