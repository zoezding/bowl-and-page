import Hummingbird
import HummingbirdTesting
import Testing

@testable import App

@Suite
struct SessionTests {
    /// What someone with an invite gets is in `InviteTests`.
    @Test
    func whoeverHasNoInviteIsAStranger() async throws {
        let app = Application(router: try buildRouter(handlers: .forTests()))
        try await app.test(.router) { client in
            try await client.execute(uri: "/api/session", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.contentType]?.hasPrefix("application/json") == true)
                #expect(String(buffer: response.body) == #"{"who":"stranger"}"#)
            }
        }
    }
}
