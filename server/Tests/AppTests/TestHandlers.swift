import EntryReader
import Foundation
import Logging
import PostgresNIO

@testable import App

extension Handlers {
    /// What the tests ask: the real `content/` and badge rules, and no database.
    static func forTests(
        isDatabaseUp: Bool = true,
        findInvite: @escaping FindInvite = { _ in nil },
        diary: any Diary = EmptyDiary()
    ) throws -> Handlers {
        let book = try Book(folder: contentFolder)
        return Handlers(
            book: book,
            questions: try QuestionPicker(folder: contentFolder, book: book),
            challengeQuestions: try ChallengeQuestions(folder: contentFolder, book: book),
            isDatabaseUp: { isDatabaseUp },
            findInvite: findInvite,
            diary: diary,
            safety: try SafetyMessages(folder: contentFolder),
            replies: try Replies(folder: contentFolder, book: book),
            headlines: try Headlines(folder: contentFolder, book: book),
            pages: try ReadyMadePages(folder: contentFolder, book: book),
            sortEntry: { _, _ in .saved }
        )
    }
}

extension EntrySorter {
    /// With the messages of the real `content/`. Without `pickBadge`, no entry brings a badge. Without `readings`,
    /// Claude reads as much of one person as there is.
    static func forTests(
        _ postgres: PostgresClient, reader: any EntryReader, pickBadge: @escaping PickBadge = { _ in nil },
        everyBadge: @escaping FindBadges = { _ in [] }, readings: DailyLimit = DailyLimit(.max),
        logger: Logger = Logger(label: "tests"), now: @escaping @Sendable () -> Date = { .now }
    ) throws -> EntrySorter {
        let book = try Book(folder: contentFolder)
        return EntrySorter(
            postgres: postgres, reader: reader,
            budget: ClaudeBudget(postgres: postgres, perMonth: 5, logger: logger), readings: readings,
            safety: try SafetyMessages(folder: contentFolder),
            pickBadge: pickBadge, everyBadge: everyBadge,
            questions: try QuestionPicker(folder: contentFolder, book: book), hidden: HiddenBadges(book: book),
            logger: logger, now: now
        )
    }
}

extension WeekWriter {
    static func forTests(
        _ diary: DatabaseDiary, writer: any SummaryWriter, now: @escaping @Sendable () -> Date
    ) throws -> WeekWriter {
        let book = try Book(folder: contentFolder)
        let questions = try QuestionPicker(folder: contentFolder, book: book)
        return WeekWriter(
            diary: diary, writer: writer,
            budget: ClaudeBudget(postgres: diary.postgres, perMonth: 5, logger: diary.logger), questions: questions,
            sentences: WeekSentences(book: book, questions: questions), now: now)
    }
}

/// Nobody has written anything, and nobody can.
struct EmptyDiary: Diary {
    func owner(in browser: SessionToken, at now: Date) async throws -> DiaryOwner? { nil }
    func signIn(
        _ account: GoogleAccount, in browser: SessionToken?, with invite: InviteCode?, at now: Date
    ) async throws -> SignedIn { .noInvite }
    func signOut(_ browser: SessionToken) async throws -> Bool { false }
    func left(with invite: InviteCode?, at now: Date) async throws -> Int { 3 }
    func save(_ writing: Writing, at now: Date) async throws -> Saved { .refused(.noInvite) }
    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func edit(
        _ entry: UUID, making change: EntryChange, in browser: SessionToken, at now: Date
    ) async throws -> Bool? { nil }
    func ownQuestion(
        for badge: String, of entry: UUID, in browser: SessionToken, at now: Date
    ) async throws -> Question? { nil }
    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
    func oneDay(_ date: String, in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
    func badges(in browser: SessionToken, at now: Date) async throws -> Badges? { nil }
    func entries(with food: String, in browser: SessionToken, at now: Date) async throws -> [Badges.Quote] { [] }
    func colour(
        _ badge: String, in browser: SessionToken, from timeZone: TimeZone, at now: Date
    ) async throws -> Kept? { nil }
    func addReader(
        colouring badge: String, from timeZone: TimeZone, at now: Date
    ) async throws -> (SessionToken, Kept) { (SessionToken(), Kept(date: day(of: now, in: timeZone))) }
    func challenges(in browser: SessionToken, at now: Date) async throws -> [Challenge]? { nil }
    func startChallenge(
        of chapter: Int, asking questions: [String], in browser: SessionToken, at now: Date
    ) async throws -> Challenge? { nil }
    func answerChallenge(
        of chapter: Int, _ question: String, isRight: Bool, in browser: SessionToken, at now: Date
    ) async throws -> AnsweredChallenge? { nil }
    func stamp(
        _ chapter: Int, pressing press: Challenge.Press, in browser: SessionToken, from timeZone: TimeZone,
        at now: Date
    ) async throws -> Challenge? { nil }
    func settings(
        in browser: SessionToken, changing change: SettingsChange, at now: Date
    ) async throws -> DiarySettings? { nil }
    func leaveOut(
        _ food: String, _ isLeftOut: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Bool { false }
    func margin(
        of section: String, aboutMeals: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Margin? { nil }
    func write(
        _ note: String, inMarginOf section: String, in browser: SessionToken, at now: Date
    ) async throws -> Bool { false }
    func week(with date: String?, in browser: SessionToken, at now: Date) async throws -> Week? { nil }
    func latestWeek(in chat: Int64, at now: Date) async throws -> Week? { nil }
    func today(in chat: Int64, at now: Date) async throws -> LatestDays? { nil }
    func undoLast(in chat: Int64, for message: Int64, at now: Date) async throws -> Undone? { nil }
    func keepQuestion(from monday: String?, in browser: SessionToken, at now: Date) async throws {}
    func give(_ badge: HiddenBadges.JustNow, to browser: SessionToken, at now: Date) async throws {}
    func linkToTelegram(
        in browser: SessionToken, tickedIn timeZone: TimeZone?, at now: Date
    ) async throws -> LinkToTelegram? { nil }
    func disconnectTelegram(in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func connect(_ chat: Int64, with code: TelegramCode?, at now: Date) async throws -> ChatConnection { .toNone }
    func disconnect(_ chat: Int64) async throws -> Bool { false }
    func isConnected(_ chat: Int64) async throws -> Bool { false }
    func save(_ entry: ChatEntry, at now: Date) async throws -> SavedInChat { .nowhere }
    func takeOffer(after entry: UUID, in chat: Int64, at now: Date) async throws -> Bool { false }
    func turnOnQuestions(
        atMealtimes: Bool, afterMeals: Bool, in chat: Int64, at now: Date
    ) async throws -> AskedInChat? { nil }
    func turnOffQuestions(in chat: Int64) async throws {}
    func takeAnswer(about entry: UUID, at now: Date) async throws -> AnswerInChat? { nil }
    func entriesToAnswer(at now: Date) async throws -> [UUID] { [] }
    func entry(_ id: UUID, in chat: Int64, at now: Date) async throws -> AnswerInChat? { nil }
    func save(_ answer: Answer, in chat: Int64, at now: Date) async throws {}
    func everything(in browser: SessionToken, at now: Date) async throws -> String? { nil }
    func stopMondayEmail(with key: EmailKey) async throws -> Bool { false }
    func deleteAccount(in browser: SessionToken, at now: Date) async throws -> Bool { false }
}

/// Says that everything is saved, without a database.
struct AlwaysWritten: Diary {
    func owner(in browser: SessionToken, at now: Date) async throws -> DiaryOwner? { nil }
    func signIn(
        _ account: GoogleAccount, in browser: SessionToken?, with invite: InviteCode?, at now: Date
    ) async throws -> SignedIn { .noInvite }
    func signOut(_ browser: SessionToken) async throws -> Bool { false }
    func left(with invite: InviteCode?, at now: Date) async throws -> Int { 3 }
    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func edit(
        _ entry: UUID, making change: EntryChange, in browser: SessionToken, at now: Date
    ) async throws -> Bool? { nil }
    func ownQuestion(
        for badge: String, of entry: UUID, in browser: SessionToken, at now: Date
    ) async throws -> Question? { nil }
    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
    func oneDay(_ date: String, in browser: SessionToken, at now: Date) async throws -> LatestDays? { nil }
    func badges(in browser: SessionToken, at now: Date) async throws -> Badges? { nil }
    func entries(with food: String, in browser: SessionToken, at now: Date) async throws -> [Badges.Quote] { [] }
    func colour(
        _ badge: String, in browser: SessionToken, from timeZone: TimeZone, at now: Date
    ) async throws -> Kept? { nil }
    func addReader(
        colouring badge: String, from timeZone: TimeZone, at now: Date
    ) async throws -> (SessionToken, Kept) { (SessionToken(), Kept(date: day(of: now, in: timeZone))) }
    func challenges(in browser: SessionToken, at now: Date) async throws -> [Challenge]? { nil }
    func startChallenge(
        of chapter: Int, asking questions: [String], in browser: SessionToken, at now: Date
    ) async throws -> Challenge? { nil }
    func answerChallenge(
        of chapter: Int, _ question: String, isRight: Bool, in browser: SessionToken, at now: Date
    ) async throws -> AnsweredChallenge? { nil }
    func stamp(
        _ chapter: Int, pressing press: Challenge.Press, in browser: SessionToken, from timeZone: TimeZone,
        at now: Date
    ) async throws -> Challenge? { nil }
    func settings(
        in browser: SessionToken, changing change: SettingsChange, at now: Date
    ) async throws -> DiarySettings? { nil }
    func leaveOut(
        _ food: String, _ isLeftOut: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Bool { false }
    func margin(
        of section: String, aboutMeals: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Margin? { nil }
    func write(
        _ note: String, inMarginOf section: String, in browser: SessionToken, at now: Date
    ) async throws -> Bool { false }
    func week(with date: String?, in browser: SessionToken, at now: Date) async throws -> Week? { nil }
    func latestWeek(in chat: Int64, at now: Date) async throws -> Week? { nil }
    func today(in chat: Int64, at now: Date) async throws -> LatestDays? { nil }
    func undoLast(in chat: Int64, for message: Int64, at now: Date) async throws -> Undone? { nil }
    func keepQuestion(from monday: String?, in browser: SessionToken, at now: Date) async throws {}
    func give(_ badge: HiddenBadges.JustNow, to browser: SessionToken, at now: Date) async throws {}
    func linkToTelegram(
        in browser: SessionToken, tickedIn timeZone: TimeZone?, at now: Date
    ) async throws -> LinkToTelegram? { nil }
    func disconnectTelegram(in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func connect(_ chat: Int64, with code: TelegramCode?, at now: Date) async throws -> ChatConnection { .toNone }
    func disconnect(_ chat: Int64) async throws -> Bool { false }
    func isConnected(_ chat: Int64) async throws -> Bool { false }
    func save(_ entry: ChatEntry, at now: Date) async throws -> SavedInChat { .nowhere }
    func takeOffer(after entry: UUID, in chat: Int64, at now: Date) async throws -> Bool { false }
    func turnOnQuestions(
        atMealtimes: Bool, afterMeals: Bool, in chat: Int64, at now: Date
    ) async throws -> AskedInChat? { nil }
    func turnOffQuestions(in chat: Int64) async throws {}
    func takeAnswer(about entry: UUID, at now: Date) async throws -> AnswerInChat? { nil }
    func entriesToAnswer(at now: Date) async throws -> [UUID] { [] }
    func entry(_ id: UUID, in chat: Int64, at now: Date) async throws -> AnswerInChat? { nil }
    func save(_ answer: Answer, in chat: Int64, at now: Date) async throws {}
    func everything(in browser: SessionToken, at now: Date) async throws -> String? { nil }
    func stopMondayEmail(with key: EmailKey) async throws -> Bool { false }
    func deleteAccount(in browser: SessionToken, at now: Date) async throws -> Bool { false }
    func save(_ writing: Writing, at now: Date) async throws -> Saved {
        .written(Trial(left: 2, keptUntil: "2027-01-03"), newBrowser: nil, isSorted: false)
    }
}

/// What `policy/build.sh` made.
let compiledRules = repository.appending(path: "build/policy")
let contentFolder = repository.appending(path: "content")

/// The top folder of the repo.
let repository = URL(filePath: #filePath)
    .deletingLastPathComponent()  // AppTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // server
    .deletingLastPathComponent()
