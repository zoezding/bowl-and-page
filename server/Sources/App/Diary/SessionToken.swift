import Crypto
import Foundation
import Hummingbird

/// Opens a diary in one browser. The browser keeps it in a cookie, and the database only has its hash.
struct SessionToken: Equatable, Sendable {
    let text: String

    static let secondsWithoutAVisit: Double = 30 * 24 * 60 * 60

    init() {
        text = randomSecret()
    }

    /// Nil when it can't be one of ours, so we don't ask the database about it.
    init?(_ text: String) {
        guard isRandomSecret(text) else { return nil }
        self.text = text
    }

    var hash: ByteBuffer {
        ByteBuffer(bytes: SHA256.hash(data: Data(text.utf8)))
    }
}
