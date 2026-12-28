import API
import EntryReader
import Foundation

/// What to answer when an entry doesn't belong in the diary. The words are in `content/replies.json`.
struct Replies: Sendable {
    /// What our bot answers.
    let telegram: Telegram
    private var notSaved: File.NotSaved
    private var book: Book

    /// Fails if a reply is missing, or leads to a page that isn't there.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL, book: Book) throws {
        let file = try readContent("replies.json", in: folder, as: File.self)
        (notSaved, telegram) = (file.notSaved, file.telegram)
        self.book = book
        for reply in [notSaved.whatToEat, notSaved.allergy, notSaved.isItTrue] where link(of: reply) == nil {
            throw LeadsNowhere(reply: reply.reply)
        }
    }

    /// Nil for an entry that is saved.
    func answer(to reading: EntryReading) -> Components.Schemas.NotSaved? {
        guard !reading.isToKeep else { return nil }
        switch reading.situation {
        case .log: return nil
        case .unrelated: return unrelated
        case .unreadable: return .init(reply: unreadable)
        case .notEaten, .maybeNotEaten: return .init(reply: notSaved.notEaten.reply, offer: .meal)
        case .question: break
        }
        var reply = notSaved.question
        switch reading.question {
        case .whatToEat: reply = notSaved.whatToEat
        case .withMedicine: reply = notSaved.withMedicine
        case .allergy: reply = notSaved.allergy
        case .isItTrue: reply = notSaved.isItTrue
        case .other, .notAsked:
            reply.section = reading.aboutSection
            // No page of the book is about it.
            guard link(of: reply) != nil else { return unrelated }
        }
        return .init(reply: reply.reply, link: link(of: reply))
    }

    var unreadable: String { notSaved.unreadable.reply }

    private var unrelated: Components.Schemas.NotSaved {
        .init(reply: notSaved.unrelated.reply, offer: .words)
    }

    private func link(of reply: File.Reply) -> Components.Schemas.Link? {
        if let id = reply.section, let section = book.section(id) {
            return .init(to: "/almanac/\(id)", name: section.name)
        }
        if let chapter = book.chapters.first(where: { $0.number == reply.chapter }) {
            // Readers count chapters from 1.
            return .init(to: "/almanac/chapters/\(chapter.number + 1)", name: chapter.name)
        }
        return nil
    }

    private struct File: Decodable {
        struct Reply: Decodable {
            var reply: String
            /// The page of the book that it leads to: a section, or the opening of a chapter.
            var section: String?
            var chapter: Int?
        }
        struct NotSaved: Decodable {
            var unrelated: Reply
            var unreadable: Reply
            var notEaten: Reply
            var question: Reply
            var whatToEat: Reply
            var withMedicine: Reply
            var allergy: Reply
            var isItTrue: Reply
        }
        var notSaved: NotSaved
        var telegram: Telegram
    }

    struct Telegram: Decodable, Sendable {
        var connected: String
        /// Their chat belongs to one diary, and they came with the link of another.
        var toAnotherDiary: String
        /// For everyone we don't know, whatever they write.
        var notConnected: String
        var stopped: String
        var saved: String
        /// Claude takes longer than ten seconds, or doesn't answer.
        var stillSorting: String
        /// For a photo, a voice message or a sticker.
        var wordsOnly: String
        /// The buttons under “Did you eat this?”
        var yes: String
        var no: String
        /// After "no".
        var notSaved: String
        /// They pressed a choice, but by now their entry is gone, or it brings another badge.
        var changed: String
        /// After `/today`, without an entry.
        var nothingToday: String
        /// In front of the link under the entries of today.
        var wholeDay: String
        /// In front of the link after `/badges`.
        var badges: String
        /// After `/undo`, in front of the words that are gone.
        var undone: String
        /// They wrote nothing today, or have taken back all of it.
        var nothingToUndo: String
        /// In front of the question for next week.
        var toNotice: String
        /// In front of the link to a week.
        var wholeWeek: String
        /// The same, for a week where nothing is counted, whatever the reason.
        var noSummary: String
        /// In place of a summary, while badges are stopped. Week says it too.
        var paused: String
    }

    struct LeadsNowhere: Error {
        var reply: String
    }
}

extension EntryReading {
    /// What they ate or felt, and everything that sounds serious.
    var isToKeep: Bool {
        situation == .log || safety != .allClear
    }
}
