import Crypto
import Foundation
import Hummingbird

/// The secret part of an invite link, such as `7k2q9mxw4hptc3vd`. The browser keeps it in a cookie,
/// and the database only has its hash.
struct InviteCode: Equatable, Sendable {
    let text: String

    // Without 0, 1, i, l and o, so nobody mixes them up.
    private static let characters = Array("abcdefghjkmnpqrstuvwxyz23456789")
    private static let length = 16

    /// A new one. There are 31 characters for each of the 16 places, far too many to try them all.
    init() {
        text = String((0..<Self.length).map { _ in Self.characters.randomElement()! })
    }

    /// Nil when it can't be one of ours, so we don't ask the database about it.
    init?(_ text: String) {
        guard text.count == Self.length, text.allSatisfy({ Self.characters.contains($0) }) else {
            return nil
        }
        self.text = text
    }

    var hash: ByteBuffer {
        ByteBuffer(bytes: SHA256.hash(data: Data(text.utf8)))
    }
}
