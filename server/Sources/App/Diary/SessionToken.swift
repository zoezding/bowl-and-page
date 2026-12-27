import Crypto
import Foundation
import Hummingbird

/// Opens a diary in one browser. The browser keeps it in a cookie, and the database only has its hash.
struct SessionToken: Equatable, Sendable {
    /// 32 random bytes, two letters or digits for each.
    let text: String

    static let secondsWithoutAVisit: Double = 30 * 24 * 60 * 60

    init() {
        text = (0..<32).map { _ in String(format: "%02x", UInt8.random(in: .min ... .max)) }.joined()
    }

    /// Nil when it can't be one of ours, so we don't ask the database about it.
    init?(_ text: String) {
        guard text.utf8.count == 64, text.allSatisfy({ "0123456789abcdef".contains($0) }) else {
            return nil
        }
        self.text = text
    }

    var hash: ByteBuffer {
        ByteBuffer(bytes: SHA256.hash(data: Data(text.utf8)))
    }
}
