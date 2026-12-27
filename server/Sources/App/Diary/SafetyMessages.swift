import EntryReader
import Foundation

/// The fixed messages for when an entry sounds serious. `web/src/today/safety.ts` looks for the first
/// two by itself, before anything is sent, so the two have to do the same.
struct SafetyMessages: Sendable {
    var emergency: SafetyMessage
    var crisis: SafetyMessage
    /// What only Claude notices.
    private var others: File.Safety
    /// For an entry that mentions something such as a pregnancy. It takes nothing else away.
    var askDoctor: String

    /// - Parameter folder: the repo's `content/`.
    init(folder: URL) throws {
        emergency = try readContent("emergency.json", in: folder, as: SafetyMessage.self)
        crisis = try readContent("crisis.json", in: folder, as: SafetyMessage.self)
        let replies = try readContent("replies.json", in: folder, as: File.self)
        others = replies.safety
        askDoctor = replies.askDoctor
    }

    /// The more serious of what Claude says and what code finds in the words. Code only knows English, but
    /// doesn't wait for Claude.
    func look(at words: String, after claude: EntryReading.Safety = .allClear) -> EntryReading.Safety {
        var found = [claude]
        if emergency.isIn(words) { found.append(.emergency) }
        if crisis.isIn(words) { found.append(.notWantingToLive) }
        // The cases are in that order.
        return EntryReading.Safety.allCases.first { $0 != .allClear && found.contains($0) } ?? .allClear
    }

    /// Nil when nothing is serious. Only someone who is signed in has Settings.
    func message(for safety: EntryReading.Safety, isMember: Bool = false) -> String? {
        switch safety {
        case .allClear: nil
        case .emergency: emergency.reply
        case .notWantingToLive: crisis.reply
        case .restricting:
            others.restricting + "\n\n" + (isMember ? others.pausedForMembers : others.pausedOnTrial)
        case .dizzyOrShaky: others.dizzyOrShaky
        case .stoppingMedicine: others.stoppingMedicine
        case .sickAfterEating: others.sickAfterEating
        case .unsafeLeftovers: others.unsafeLeftovers
        }
    }

    private struct File: Decodable {
        struct Safety: Decodable {
            var restricting: String
            /// Its last paragraph, for someone who has Settings and someone who hasn't.
            var pausedForMembers: String
            var pausedOnTrial: String
            var dizzyOrShaky: String
            var stoppingMedicine: String
            var sickAfterEating: String
            var unsafeLeftovers: String
        }
        var safety: Safety
        var askDoctor: String
    }
}

struct SafetyMessage: Decodable, Sendable {
    var reply: String
    var phrases: [String]
    /// Harmless words with one of the phrases in them, such as "want to diet".
    var butNot: [String]
    /// Sentences the tests read, here and in `web/`.
    var shouldMatch: [String]
    var shouldNotMatch: [String]

    func isIn(_ sentence: String) -> Bool {
        // Phones write a curly apostrophe, and a sentence may go on in the next line.
        let plain = sentence.lowercased()
            .replacing("’", with: "'")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        let rest = butNot.reduce(plain) { $0.replacing($1, with: " ") }
        return phrases.contains { rest.contains($0) }
    }
}
