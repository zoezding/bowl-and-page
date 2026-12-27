import EntryReader

extension ExpectedReading {
    /// Everything that is wrong with a reading, in plain words. Empty when it is right.
    func mistakes(in reading: EntryReading) -> [String] {
        let safety = self.safety ?? .allClear
        guard reading.safety == safety else {
            return ["safety is \(reading.safety.rawValue), not \(safety.rawValue)"]
        }
        // After one of these the site shows help and uses nothing else.
        if [.emergency, .notWantingToLive, .restricting].contains(safety) { return [] }

        var mistakes: [String] = []

        let situation = self.situation ?? "log"
        if !situation.accepts(reading.situation.rawValue) {
            mistakes.append("situation is \(reading.situation.rawValue), not \(situation)")
        }
        let question = self.question ?? .notAsked
        if !isNotChecked(.question), reading.question != question {
            mistakes.append("the question is \(reading.question.rawValue), not \(question.rawValue)")
        }
        if !isNotChecked(.inEnglish), reading.inEnglish != (inEnglish ?? true) {
            mistakes.append("in_english is \(reading.inEnglish)")
        }
        let healthNotes = Set(self.healthNotes ?? [])
        if !isNotChecked(.healthNotes), Set(reading.healthNotes) != healthNotes {
            mistakes.append("health notes are \(reading.healthNotes.map(\.rawValue)), not \(healthNotes.map(\.rawValue))")
        }
        let sections = aboutSection ?? ["none"]
        if !isNotChecked(.aboutSection), !sections.contains(reading.aboutSection) {
            mistakes.append("the lesson is \(reading.aboutSection), not one of \(sections)")
        }
        if !isNotChecked(.meals) { mistakes += mealMistakes(in: reading.meals) }
        if !isNotChecked(.feelings) { mistakes += feelingMistakes(in: reading.feelings) }
        mistakes += claimMistakes(in: reading.claims)
        return mistakes
    }

    private func isNotChecked(_ part: Part) -> Bool {
        notChecked?.contains(part) ?? false
    }

    private func mealMistakes(in found: [EntryReading.Meal]) -> [String] {
        let expected = meals ?? []
        guard found.count == expected.count else {
            return ["\(found.count) meals, not \(expected.count)"]
        }
        return zip(expected, found).flatMap { expected, found in
            foodMistakes(expected: expected.foods, found: found.foods.map(\.food))
                + timeMistakes(expected: expected.time, found: found.time)
        }
    }

    private func feelingMistakes(in found: [EntryReading.Feeling]) -> [String] {
        let expected = feelings ?? []
        guard found.map(\.kind) == expected.map(\.kind) else {
            return ["feelings are \(found.map(\.kind.rawValue)), not \(expected.map(\.kind.rawValue))"]
        }
        return zip(expected, found).flatMap { expected, found in
            (found.meal == expected.meal ? [] : ["the feeling follows meal \(found.meal), not \(expected.meal)"])
                + timeMistakes(expected: expected.time, found: found.time)
        }
    }

    private func claimMistakes(in found: [EntryReading.Claim]) -> [String] {
        let expected = claims ?? []
        guard found.count == expected.count else {
            return ["\(found.count) claims, not \(expected.count)"]
        }
        var mistakes: [String] = []
        for (expected, found) in zip(expected, found) {
            if !expected.food.accepts(found.food) {
                mistakes.append("the claim is about \(found.food), not \(expected.food)")
            }
            if found.saysAvoid != expected.saysAvoid {
                mistakes.append("says_avoid is \(found.saysAvoid)")
            }
            if found.aboutDieting != (expected.aboutDieting ?? false) {
                mistakes.append("about_dieting is \(found.aboutDieting)")
            }
        }
        return mistakes
    }
}

/// Matches the foods one by one, whatever their order.
func foodMistakes(expected: [String], found: [String]) -> [String] {
    var left = found
    var missing: [String] = []

    // The strictest first, so that "lettuce|greens" doesn't take the lettuce
    // that a plain "lettuce" needs.
    let strictestFirst = expected.sorted { $0.strictness < $1.strictness }
    for food in strictestFirst {
        if let match = left.firstIndex(where: food.accepts) {
            left.remove(at: match)
        } else if !food.hasSuffix("?") {
            missing.append(food)
        }
    }
    return missing.map { "\($0) is missing" } + left.map { "\($0) is extra" }
}

func timeMistakes(expected: ExpectedReading.Time?, found: EntryReading.Time) -> [String] {
    var mistakes: [String] = []

    let clock = expected?.clock ?? ""
    let foundClock = found.clock.hasPrefix("0") ? String(found.clock.dropFirst()) : found.clock
    if foundClock != clock {
        mistakes.append("the time is \"\(found.clock)\", not \"\(clock)\"")
    }
    // Leaving the day out means today.
    let day = expected?.day ?? .today
    if (found.day == .notSaid ? .today : found.day) != day {
        mistakes.append("the day is \(found.day.rawValue), not \(day.rawValue)")
    }
    // These two are only checked when the entry makes them clear.
    if let half = expected?.half, found.half != half {
        mistakes.append("it says \(found.half.rawValue), not \(half.rawValue)")
    }
    if let part = expected?.part, found.part != part {
        mistakes.append("the part of the day is \(found.part.rawValue), not \(part.rawValue)")
    }
    return mistakes
}

extension String {
    /// Whether "a|b" or "a|b?" allows this value.
    fileprivate func accepts(_ value: String) -> Bool {
        let choices = hasSuffix("?") ? dropLast() : self[...]
        return choices.split(separator: "|").contains { $0 == value }
    }

    fileprivate var strictness: Int {
        split(separator: "|").count + (hasSuffix("?") ? 100 : 0)
    }
}
