import API
import EntryReader
import Foundation

/// Where people and what they wrote are kept. Tests that need no database have an empty one.
protocol Diary: Sendable {
    /// Whose diary this browser opens, or nil when it has none. Whoever only answered in the book has none
    /// yet. Coming back counts as a visit.
    func owner(in browser: SessionToken, at now: Date) async throws -> DiaryOwner?

    /// How many entries someone new can write. Until the site is open, that depends on their invite.
    func left(with invite: InviteCode?, at now: Date) async throws -> Int

    func save(_ writing: Writing, at now: Date) async throws -> Saved

    /// Deletes one of their own entries, with everything Claude found in it, and the food badge if it is their
    /// latest. False without such an entry.
    func undo(_ entry: UUID, in browser: SessionToken, at now: Date) async throws -> Bool

    /// Whether it's still sorted after that. Nil when the diary of this browser has no such entry.
    func edit(
        _ entry: UUID, making change: EntryChange, in browser: SessionToken, at now: Date
    ) async throws -> Bool?

    /// The question about their own words that an entry of theirs brought with this badge. Nil when the
    /// badge came without one.
    func ownQuestion(
        for badge: String, of entry: UUID, in browser: SessionToken, at now: Date
    ) async throws -> Question?

    /// Saves an answer to the question of a badge, and colours the badge in when it's right. False when
    /// no entry of theirs brought this badge.
    func save(_ answer: Answer, in browser: SessionToken, at now: Date) async throws -> Bool

    /// Nil without a diary.
    func days(in browser: SessionToken, at now: Date) async throws -> LatestDays?

    /// Only this day, such as "2026-12-24". Nil also when they wrote nothing on it.
    func oneDay(_ date: String, in browser: SessionToken, at now: Date) async throws -> LatestDays?

    /// The badges that are coloured in, in the book or in Today. Nil when we know nothing about this browser.
    func badges(in browser: SessionToken, at now: Date) async throws -> Badges?

    /// What they wrote on the latest days with one of the 36 foods, the latest first. None without a diary, and
    /// while badges are stopped.
    func entries(with food: String, in browser: SessionToken, at now: Date) async throws -> [Badges.Quote]

    /// Colours a badge in after a right answer in the book. Nil when we know nothing about this browser. The
    /// time zone of the browser only counts for someone who hasn't written anything yet.
    func colour(
        _ badge: String, in browser: SessionToken, from timeZone: TimeZone, at now: Date
    ) async throws -> Kept?

    /// The first badge of someone we know nothing about. Without an account, it stays for seven days.
    func addReader(
        colouring badge: String, from timeZone: TimeZone, at now: Date
    ) async throws -> (SessionToken, Kept)

    /// Opens the diary of a Google account in this browser. The first time, the trial of this browser
    /// becomes that diary, and without a trial the invite is enough. Once the site is open, it doesn't take an
    /// invite either. Later, a trial joins it.
    func signIn(
        _ account: GoogleAccount, in browser: SessionToken?, with invite: InviteCode?, at now: Date
    ) async throws -> SignedIn

    /// Only for this browser. False when nobody was signed in here, so a trial keeps its key.
    func signOut(_ browser: SessionToken) async throws -> Bool

    // These are only for someone who is signed in. For everyone else they are nil, or false.

    /// The ones they started, in the order of the chapters.
    func challenges(in browser: SessionToken, at now: Date) async throws -> [Challenge]?

    /// Starts one, in place of the one before.
    func startChallenge(
        of chapter: Int, asking questions: [String], in browser: SessionToken, at now: Date
    ) async throws -> Challenge?

    /// Nil also when their challenge doesn't ask this question now.
    func answerChallenge(
        of chapter: Int, _ question: String, isRight: Bool, in browser: SessionToken, at now: Date
    ) async throws -> AnsweredChallenge?

    /// Nil also when they haven't earned the stamp. The time zone of the browser only counts for someone who
    /// hasn't written anything yet.
    func stamp(
        _ chapter: Int, pressing press: Challenge.Press, in browser: SessionToken, from timeZone: TimeZone,
        at now: Date
    ) async throws -> Challenge?

    /// Changes what isn't nil, and answers with all settings as they are then.
    func settings(
        in browser: SessionToken, changing change: SettingsChange, at now: Date
    ) async throws -> DiarySettings?

    /// Marks a food “I don’t eat this”, or takes that back.
    func leaveOut(_ food: String, _ isLeftOut: Bool, in browser: SessionToken, at now: Date) async throws -> Bool

    /// Their own margin of a section. Nil unless they are signed in.
    ///
    /// - Parameter aboutMeals: whether it's a meal that brings the badge of this section.
    func margin(
        of section: String, aboutMeals: Bool, in browser: SessionToken, at now: Date
    ) async throws -> Margin?

    /// Saves what they wrote in a margin. False while the badge is still in pencil.
    func write(_ note: String, inMarginOf section: String, in browser: SessionToken, at now: Date) async throws -> Bool

    /// The week that has this day. Without one, the last week that is over and has an entry, or else the one that
    /// is still going. Nil when it is over and they wrote nothing in it, and unless they are signed in.
    func week(with date: String?, in browser: SessionToken, at now: Date) async throws -> Week?

    /// The question of this week stays in Today until the next Sunday. With nil, none does.
    func keepQuestion(from monday: String?, in browser: SessionToken, at now: Date) async throws

    /// The hidden badge for what they just did, unless they have it.
    func give(_ badge: HiddenBadges.JustNow, to browser: SessionToken, at now: Date) async throws

    /// The code of a new link to our bot, in place of the one before. Nil unless they are signed in. The time zone
    /// is where they are, once both boxes are ticked.
    func linkToTelegram(
        in browser: SessionToken, tickedIn timeZone: TimeZone?, at now: Date
    ) async throws -> LinkToTelegram?

    /// False unless they are signed in.
    func disconnectTelegram(in browser: SessionToken, at now: Date) async throws -> Bool

    // These know someone by the number of their chat with our bot.

    /// They pressed Start, with the code of a link or without one.
    func connect(_ chat: Int64, with code: TelegramCode?, at now: Date) async throws -> ChatConnection

    /// False when it wasn't connected.
    func disconnect(_ chat: Int64) async throws -> Bool

    func isConnected(_ chat: Int64) async throws -> Bool

    /// Puts what they wrote in the chat into their diary.
    func save(_ entry: ChatEntry, at now: Date) async throws -> SavedInChat

    /// What the bot has to say about an entry that is sorted. Only the first time: whoever asks says it. Nil also
    /// when they have disconnected since.
    func takeAnswer(about entry: UUID, at now: Date) async throws -> AnswerInChat?

    /// Everyone's entries that are sorted, while nobody has said so in the chat.
    func entriesToAnswer(at now: Date) async throws -> [UUID]

    /// What the bot said about an entry, as it is by now. Nil when the chat isn't connected, and without an entry when
    /// it isn't in their diary.
    func entry(_ id: UUID, in chat: Int64, at now: Date) async throws -> AnswerInChat?

    /// The same as on the page, only that a button pressed twice counts once.
    func save(_ answer: Answer, in chat: Int64, at now: Date) async throws

    /// Today without the days before it, and without a day when they wrote nothing. Nil when the chat isn't connected.
    func today(in chat: Int64, at now: Date) async throws -> LatestDays?

    /// Undoes the last entry they wrote, wherever that was, but only one from today. Nil when the chat isn't connected.
    ///
    /// - Parameter message: the number of theirs that asks for it. The same one undoes nothing more.
    func undoLast(in chat: Int64, for message: Int64, at now: Date) async throws -> Undone?

    /// The same as `week(with: nil, …)`. Nil when the chat isn't connected.
    func latestWeek(in chat: Int64, at now: Date) async throws -> Week?

    /// Whether to ask now if they want questions at mealtimes. Yes only once, and only after an entry with nothing
    /// serious in it.
    func takeOffer(after entry: UUID, in chat: Int64, at now: Date) async throws -> Bool

    /// Turns on the questions they want, and leaves the other kind as it is. While badges are stopped, all stay off. Nil
    /// when the chat isn't connected.
    func turnOnQuestions(atMealtimes: Bool, afterMeals: Bool, in chat: Int64, at now: Date) async throws -> AskedInChat?

    /// Both kinds.
    func turnOffQuestions(in chat: Int64) async throws

    // And these again for whoever is signed in.

    /// Every record we have about them, as JSON.
    func everything(in browser: SessionToken, at now: Date) async throws -> String?

    /// Turns off the email on Mondays for whoever got this key in one. False when it is nobody's.
    func stopMondayEmail(with key: EmailKey) async throws -> Bool

    /// Deletes every record we have about them, their invite too.
    func deleteAccount(in browser: SessionToken, at now: Date) async throws -> Bool
}

struct DiarySettings: Equatable, Sendable {
    var email: String?
    /// All they ever wrote.
    var entries: Int
    /// The first day with an entry, such as "2027-01-04".
    var begunOn: String?
    /// Nil until their first entry, which brings it.
    var timeZone: TimeZone?
    var mealtimes = Mealtimes()
    /// Everything they mentioned in any entry they still have.
    var healthNotes: Set<EntryReading.HealthNote> = []
    var badgesStoppedAt: Date?
    var isTelegramConnected = false
    var questions = BotQuestions()
    /// The short one that says their week is ready. Off until they turn it on.
    var getsMondayEmail = false
}

/// What our bot asks by itself.
struct BotQuestions: Equatable, Sendable {
    /// What they had. Off until they turn it on.
    var atMealtimes = false
    /// The ones it asks about then.
    var meals = Mealtimes.Meal.allCases
    /// How it sat, two hours later. Off, too.
    var afterMeals = false
}

struct SettingsChange: Equatable, Sendable {
    var timeZone: TimeZone?
    var mealtimes: Mealtimes?
    var forget: EntryReading.HealthNote?
    var badges: Badges?
    /// “Not now”, under the line in Today about our bot.
    var closesTelegramLine = false
    var questions: BotQuestions?
    var mondayEmail: Bool?

    enum Badges: Equatable, Sendable {
        case turnOn
        /// They took it back.
        case stopAgain(since: Date)
    }
}

enum DiaryOwner: Equatable, Sendable {
    case onTrial(Trial)
    /// Signed in, without a limit or an end. Without a trial, they haven't ticked anything yet.
    /// `suggestsTelegram` until they connect our bot, or say “Not now”.
    case member(hasTicked: Bool, invite: Invite?, suggestsTelegram: Bool)
}

enum SignedIn: Equatable, Sendable {
    /// `entries` is how many came from the trial of this browser.
    case signedIn(SessionToken, entries: Int)
    /// A new account without an invite, while it takes one. We keep nothing about it.
    case noInvite
    /// Another account came with this invite before.
    case seatTaken
}

struct Trial: Equatable, Sendable {
    var left: Int
    /// The day it runs out, such as "2027-01-03".
    var keptUntil: String
}

/// What arrives when someone presses Write it down.
struct Writing: Sendable {
    /// The browser makes it, so sending it again saves nothing new.
    var id = UUID()
    var words: String
    var browser: SessionToken?
    var invite: InviteCode?
    /// Where they are, once both boxes are ticked. Only their first entry needs it.
    var tickedIn: TimeZone?
    /// What they tapped after "Not saved".
    var saveAs: Components.Schemas.SaveAs?
    /// Asked before someone new starts a trial, once the site is open to everyone. It counts them.
    var mayStart: @Sendable () -> Bool = { true }
}

enum Saved: Equatable, Sendable {
    /// There is no trial once someone is signed in. `newBrowser` is there when this browser couldn't open
    /// the diary before. One that is sent again may be sorted by now, and "Save it anyway" needs no
    /// sorting. `satDown` is the name on their invite, when this is the first entry they ever wrote.
    case written(Trial?, newBrowser: SessionToken?, isSorted: Bool, satDown: String? = nil)
    case refused(Components.Schemas.RefusalReason)
    /// An entry of someone else has this id.
    case idIsTaken
}

/// Today, and the last three days with entries before it, the latest first.
struct LatestDays: Equatable, Sendable {
    var days: [Day]
    /// They are signed in, so they have Settings.
    var isMember = false
    /// Since they wrote about barely eating, nothing brings a badge or a question.
    var areBadgesStopped = false
    /// Everything they mentioned in any entry they still have.
    var healthNotes: Set<EntryReading.HealthNote> = []
    /// The knowledge badges they have.
    var coloured: Set<String> = []
    /// The Monday of last week, if they keep its question in Today.
    var weekInToday: String?
}

struct Day: Equatable, Sendable {
    /// Such as "2026-12-24".
    var date: String
    /// From morning to evening. One about two days is on both.
    var entries: [Entry]
    /// Nothing in their diary is from an earlier day.
    var isFirst = false
}

struct Entry: Equatable, Sendable {
    /// In UTF-16 code units, as a browser counts.
    static let longest = 500

    var id: UUID
    var words: String
    /// On the clock where they were, such as "9:05": its first meal or feeling of this day.
    var time: String
    var state: Components.Schemas.Entry.StatePayload
    /// What Claude and code made of it, once it's sorted.
    var safety = EntryReading.Safety.allClear
    /// A meal without a word about what was in it.
    var isVague = false
    /// It answers our bot, and has no meal: "nothing", "I didn’t eat", or how the last one sat.
    var isNoMeal = false
    /// It mentions a condition or a medicine, and they haven't told us to forget it.
    var mentionsHealth = false
    /// Of its meals on this day, in the order they stand in it: ids from `content/foods.json`. Without undecided ones.
    var foods: [String] = []
    /// The one it brought, in pencil or coloured in.
    var badge: EntryBadge?
    /// The food badge it brought.
    var newFood: String?
    /// A hidden badge they have since this entry.
    var hidden: String?
    /// How many other badges its meal could bring. Only for the only entry they have.
    var moreToLearn: Int?
    /// Written today, or only sorted today. From the next day on, its message doesn't show any more.
    var isFromToday = true
    /// `time` is the moment they wrote it, and not another one they named.
    var isAboutNow = true
}

/// What is only theirs on a page of the book.
struct Margin: Equatable, Sendable {
    /// The latest entry that fits the section. Nil when there is none, and when we never quote it.
    var latest: Badges.Quote?
    /// `latest` is about something they had. Otherwise it's about how they felt, or something they heard.
    var isMeal = false
    /// The day in Today that has `latest` on it. What they wrote about last night is on yesterday.
    var day: String?
    /// When that was, on the clock where they were, such as "9:05". The page lies in the light of that hour.
    var time: String?
    /// What they wrote there. Nil while they can't, because the badge is still in pencil.
    var note: String?
    /// We remember them, because some sections never quote whoever has one of these.
    var healthNotes: Set<EntryReading.HealthNote> = []
}

struct Badges: Equatable, Sendable {
    struct Coloured: Equatable, Sendable {
        var id: String
        /// On its stamp, such as "2026-12-24".
        var date: String
        var broughtBy: Quote?
    }

    struct Waiting: Equatable, Sendable {
        var id: String
        /// Nil without a meal, and when we don't quote the entry.
        var meal: Meal?
    }

    /// What someone wrote, letter for letter. There is none of an entry that isn't in English, that says to
    /// avoid a food or is about losing weight, nor from a day on which something may be serious.
    struct Quote: Equatable, Sendable {
        /// The day it is about, such as "2026-12-24".
        var date: String
        var words: String
    }

    struct Meal: Equatable, Sendable {
        /// The day they ate it, such as "2026-12-24".
        var date: String
        /// What they called it. Empty when they only listed foods.
        var dish: String
        /// Their word for the food that brought the badge.
        var food: String?
    }

    /// The latest one last. The foods they wrote are among them.
    var coloured: [Coloured] = []
    /// Those that an entry brought and that are still in pencil, the latest one first.
    var waiting: [Waiting] = []
    /// The foods they marked “I don’t eat this” and never wrote.
    var leftOut: [String] = []
    /// The day all of them are deleted, such as "2026-12-31". Nil for whoever is signed in.
    var keptUntil: String?
    /// Since they wrote about barely eating.
    var areStopped = false
    /// Everything they mentioned in any entry they still have.
    var healthNotes: Set<EntryReading.HealthNote> = []
}

/// What becomes of a right answer in the book.
struct Kept: Equatable, Sendable {
    /// On the stamp, such as "2026-12-24". Answered right again, it is still the first one.
    var date: String
    /// The day it is deleted. Nil for whoever is signed in.
    var until: String?
}

/// What isn't nil changes.
struct EntryChange: Equatable, Sendable {
    var words: String?
    var time: Time?

    /// The new time of the first thing it says about a day.
    struct Time: Equatable, Sendable {
        /// Such as "2026-12-24".
        var day: String
        /// After midnight.
        var minutes: Int
    }
}

struct EntryBadge: Equatable, Sendable {
    /// The id of its section.
    var id: String
    /// The words that brought it. Nil when a feeling, a claim or the whole meal did.
    var broughtBy: Place?
    /// Such as "2026-12-24". Nil while it's in pencil.
    var colouredOn: String?
    /// The one about their own words.
    var ownQuestion: Question?
    /// All of them to this badge, the earliest first.
    var answers: [Given] = []

    struct Given: Equatable, Sendable {
        /// The id of the question.
        var question: String
        /// Nil when they skipped it.
        var choice: String?
        var isRight: Bool
        /// With another entry that brought the same badge.
        var isElsewhere = false
    }

    /// Where something stands in the entry, in UTF-16 code units.
    struct Place: Equatable, Sendable {
        var start: Int
        var length: Int
    }
}

/// What someone chose under the question of a badge.
struct Answer: Sendable {
    /// The one that brought the badge.
    var entry: UUID
    var badge: String
    /// The id of the question.
    var question: String
    /// Nil when they skipped it.
    var choice: String?
    var isRight: Bool
}
