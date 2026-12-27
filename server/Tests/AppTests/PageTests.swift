import Foundation
import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

@Suite
struct PageTests {
    /// A folder like the one Vite builds, only smaller.
    private func withPage(_ test: @Sendable (any TestClientProtocol) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "page-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: folder.appending(path: "assets"),
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("<h1>Bowl & Page</h1>".utf8).write(to: folder.appending(path: "index.html"))
        try Data("1".utf8).write(to: folder.appending(path: "assets/index-abc.js"))

        let app = Application(
            router: try buildRouter(handlers: .forTests(), pageFolder: folder.path())
        )
        try await app.test(.router) { client in
            try await test(client)
        }
    }

    /// So reloading works on each of them. The page decides what an address that doesn't exist shows.
    @Test(arguments: [
        "/", "/settings", "/almanac", "/almanac/cover", "/almanac/chapters/6", "/almanac/iron",
        "/almanac/foods/ice-cream", "/apiary", "/nowhere",
    ])
    func everyPageIsTheSameFile(_ address: String) async throws {
        try await withPage { client in
            try await client.execute(uri: address, method: .get) { response in
                #expect(response.status == .ok)
                #expect(String(buffer: response.body) == "<h1>Bowl & Page</h1>")
                #expect(response.headers[.contentType]?.hasPrefix("text/html") == true)
                #expect(response.headers[.contentSecurityPolicy]?.contains("default-src 'self'") == true)
                #expect(response.headers[.cacheControl] == "no-cache")
            }
        }
    }

    @Test
    func wwwLeadsToTheSamePageWithoutIt() {
        func right(_ host: String?, _ page: String) -> String? {
            rightAddress(of: host, page, siteAddress: "https://bowlandpage.test")
        }
        #expect(right("www.bowlandpage.test", "/invite/abc?a=b") == "https://bowlandpage.test/invite/abc?a=b")
        #expect(right("WWW.BowlAndPage.test", "/") == "https://bowlandpage.test/")
        // Everything else stays where it is, such as the server that asks for `/health`.
        for host in ["bowlandpage.test", "10.0.0.7:8080", "www.example.com", nil] {
            #expect(right(host, "/health") == nil)
        }
        // This would be a page of someone else.
        #expect(right("www.bowlandpage.test", "@example.com/") == nil)
    }

    @Test
    func keepsFilesWithAFingerprint() async throws {
        try await withPage { client in
            try await client.execute(uri: "/assets/index-abc.js", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.cacheControl]?.contains("immutable") == true)
            }
        }
    }

    @Test(arguments: ["/api", "/api/nothing", "/assets/gone.js", "/assets/gone", "/gone.png"])
    func whatIsNotAPageAnswersNotFound(_ address: String) async throws {
        try await withPage { client in
            try await client.execute(uri: address, method: .get) { response in
                #expect(response.status == .notFound)
            }
        }
    }

    @Test
    func answersHealthBeforeAnyFile() async throws {
        try await withPage { client in
            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.status == .ok)
            }
        }
    }
}
