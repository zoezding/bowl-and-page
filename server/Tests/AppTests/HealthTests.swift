import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

@Suite
struct HealthTests {
    @Test
    func answersOKWhenTheDatabaseIsUp() async throws {
        let app = Application(router: try buildRouter(handlers: .forTests()))
        try await app.test(.router) { client in
            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.status == .ok)
            }
        }
    }

    @Test
    func answersUnavailableWhenTheDatabaseIsDown() async throws {
        let app = Application(router: try buildRouter(handlers: .forTests(isDatabaseUp: false)))
        try await app.test(.router) { client in
            try await client.execute(uri: "/health", method: .get) { response in
                #expect(response.status == .serviceUnavailable)
            }
        }
    }
}
