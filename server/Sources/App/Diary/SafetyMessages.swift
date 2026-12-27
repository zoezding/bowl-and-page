import Foundation

/// The two messages that can't wait for Claude: an emergency, and someone who doesn't want to live.
/// The page has the same files, so it shows them without a network and before the two ticks.
struct SafetyMessages: Sendable {
    var emergency: SafetyMessage
    var crisis: SafetyMessage

    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        emergency = try readContent("emergency.json", in: folder, as: SafetyMessage.self)
        crisis = try readContent("crisis.json", in: folder, as: SafetyMessage.self)
    }

    /// An emergency comes first when a sentence has both.
    func message(for sentence: String) -> String? {
        [emergency, crisis].first { $0.isIn(sentence) }?.reply
    }
}

struct SafetyMessage: Decodable, Sendable {
    var reply: String
    var phrases: [String]
    /// Sentences the tests read, here and in `web/`.
    var shouldMatch: [String]
    var shouldNotMatch: [String]

    func isIn(_ sentence: String) -> Bool {
        // Phones write a curly apostrophe, and a sentence may go on in the next line.
        let plain = sentence.lowercased()
            .replacing("’", with: "'")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        return phrases.contains { plain.contains($0) }
    }
}
