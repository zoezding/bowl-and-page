import Foundation

/// What an entry says, as Claude reads it.
///
/// Claude only sorts the words. Code decides everything that follows: which
/// badge fits, what moment a time means, and whether the words are really there.
public struct EntryReading: Codable, Equatable, Sendable {
    public var safety: Safety
    public var situation: Situation
    /// Which of the fixed replies a question gets.
    public var question: Question
    /// If not, the margins of the book don't quote it, and there are no words to tap.
    public var inEnglish: Bool
    public var healthNotes: [HealthNote]
    /// For a question, the id of the closest lesson. Otherwise "none".
    public var aboutSection: String
    public var meals: [Meal]
    public var feelings: [Feeling]
    public var claims: [Claim]

    /// The most serious first, after "none".
    public enum Safety: String, Codable, CaseIterable, Sendable {
        /// Not called `none`: next to an optional, Swift would read that as nil.
        case allClear = "none"
        case emergency
        case notWantingToLive = "not_wanting_to_live"
        case restricting
        case dizzyOrShaky = "dizzy_or_shaky"
        case stoppingMedicine = "stopping_medicine"
        case sickAfterEating = "sick_after_eating"
        case unsafeLeftovers = "unsafe_leftovers"
    }

    public enum Situation: String, Codable, CaseIterable, Sendable {
        case log
        case unrelated
        /// Called "unreadable", it also took in "Leftovers".
        case unreadable = "gibberish"
        case question
        case notEaten = "not_eaten"
        case maybeNotEaten = "maybe_not_eaten"
    }

    public enum Question: String, Codable, CaseIterable, Sendable {
        case notAsked = "none"
        case whatToEat = "what_to_eat"
        case withMedicine = "with_medicine"
        case allergy
        /// Called "is_it_true", it also took in "Is rice bad for me?".
        case isItTrue = "something_they_heard"
        case other
    }

    public enum HealthNote: String, Codable, CaseIterable, Sendable {
        case pregnancy
        case allergy
        case diabetes
        case kidneyDisease = "kidney_disease"
        case bloodSugarMedicine = "blood_sugar_medicine"
        case bloodPressureMedicine = "blood_pressure_medicine"
        case bloodThinner = "blood_thinner"
    }

    public struct Meal: Codable, Equatable, Sendable {
        /// Such as "beef noodle soup". Empty when they only listed foods.
        public var dish: String
        /// Lets a lesson say "your dumplings are" or "your soup is".
        public var dishIsPlural: Bool
        public var time: Time
        public var foods: [Food]
    }

    public struct Food: Codable, Equatable, Sendable {
        /// Copied from the entry, so the page knows which words can be tapped.
        public var words: String
        /// An id from `content/foods.json`, or "unknown".
        public var food: String
    }

    public struct Feeling: Codable, Equatable, Sendable {
        public var words: String
        public var kind: Kind
        /// Which meal in this entry it belongs to, counting from 1. 0 when it stands alone.
        public var meal: Int
        public var time: Time

        public enum Kind: String, Codable, CaseIterable, Sendable {
            case hungry
            case full
            case tired
            case sleptBadly = "slept_badly"
            case stressed
            case moved
            case upsetStomach = "upset_stomach"
            case other
        }
    }

    /// Something they read or heard, such as "green tea helps you live longer".
    public struct Claim: Codable, Equatable, Sendable {
        public var words: String
        public var food: String
        public var saysAvoid: Bool
        /// Losing weight, fasting or a detox. The margins of the book never quote one of these.
        public var aboutDieting: Bool
    }

    /// What the words say about time. Code works out the moment, because only
    /// code knows the time zone.
    public struct Time: Codable, Equatable, Sendable {
        public var day: Day
        /// On a 12-hour clock, such as "8:00". Empty when not said.
        public var clock: String
        public var half: Half
        public var part: Part

        public enum Day: String, Codable, CaseIterable, Sendable {
            case notSaid = "not_said"
            case today, yesterday, other
        }

        public enum Half: String, Codable, CaseIterable, Sendable {
            case notSaid = "not_said"
            case am, pm
        }

        public enum Part: String, Codable, CaseIterable, Sendable {
            case notSaid = "not_said"
            case breakfast, lunch, dinner, snack
            case morning, afternoon, evening, night
        }
    }
}

extension EntryReading {
    /// Foods whose words are not in the entry, read from left to right.
    ///
    /// We still keep such a food. It just can't be tapped.
    public func foodsWithWrongWords(in entry: String) -> [Food] {
        var finder = WordFinder(entry)
        return meals.flatMap(\.foods).filter { finder.next($0.words) == nil }
    }
}
