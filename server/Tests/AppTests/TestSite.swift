import Configuration
import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

/// What a browser sends along when a page of the site asks for something.
let fromOurPage: HTTPFields = [.init("Sec-Fetch-Site")!: "same-origin"]

/// The whole server, with an empty database and the page before Vite builds it.
func withSite(_ test: @Sendable (any TestClientProtocol, ConfigReader) async throws -> Void) async throws {
    try await withEmptyDatabase { name in
        let config = testConfig(overrides: [
            "database.name": ConfigValue(.string(name), isSecret: false),
            "content.path": ConfigValue(.string(contentFolder.path()), isSecret: false),
            "page.folder": ConfigValue(.string(repository.appending(path: "web").path()), isSecret: false),
            "site.address": ConfigValue(.string("https://bowlandpage.test"), isSecret: false),
        ])
        try await buildApplication(config: config).test(.router) { client in
            try await test(client, config)
        }
    }
}

/// Runs the command that makes an invite, and takes the code out of the link it answers with.
func newCode(_ arguments: [String], config: ConfigReader) async throws -> String {
    let answer = try await makeInvite(arguments, config: config)
    let link = try #require(answer.split(separator: "\n").first)
    #expect(link.hasPrefix("https://bowlandpage.test/invite/"))
    return try #require(link.split(separator: "/").last.map(String.init))
}
