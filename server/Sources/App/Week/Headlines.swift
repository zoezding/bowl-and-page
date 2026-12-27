import API
import Foundation

/// The made-up headlines that weeks end with, to practise reading the news. They are in `content/headlines.json`.
struct Headlines: Sendable {
    private var all: [Components.Schemas.WeekHeadline] = []

    /// Fails if there is none, or if one leads to a page that isn't there.
    ///
    /// - Parameter folder: the repo's `content/`.
    init(folder: URL, book: Book) throws {
        for one in try readContent("headlines.json", in: folder, as: [Headline].self) {
            guard let section = book.section(one.section) else { throw LeadsNowhere(headline: one.headline) }
            all.append(
                .init(
                    words: one.headline, question: one.question, answer: "\(one.behind) \(one.accurate)",
                    link: .init(to: "/almanac/\(one.section)", name: section.name)))
        }
        guard !all.isEmpty else { throw LeadsNowhere(headline: "") }
    }

    /// Every week has its own, and keeps it. After the last one they start again.
    func headline(ofWeekFrom monday: String) -> Components.Schemas.WeekHeadline? {
        guard let start = moment(on: monday, at: 0, in: .gmt) else { return nil }
        let week = Int((start.timeIntervalSince1970 / (7 * 24 * 60 * 60)).rounded(.down))
        // They can date an entry before 1970. Its week has a number below zero.
        let place = week % all.count
        return all[place < 0 ? place + all.count : place]
    }

    private struct Headline: Decodable {
        var headline: String
        /// On the button.
        var question: String
        /// What the headline leaves out.
        var behind: String
        /// An accurate way to put it.
        var accurate: String
        var section: String
    }

    struct LeadsNowhere: Error {
        var headline: String
    }
}
