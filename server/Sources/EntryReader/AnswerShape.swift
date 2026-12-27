import Foundation

/// The JSON schema that Claude's answer has to follow.
///
/// It is written as text because the order matters: Claude fills in the fields
/// from top to bottom, and safety comes first. Every field is required, with a
/// value that means "nothing", because a schema may hold only 16 fields that
/// can be null.
func answerShape(foods: [KnownFood], sections: [String]) -> String {
    let time = object([
        "day": choice(of: EntryReading.Time.Day.self),
        // Before the clock, or "lunch" turns into "12:00".
        "part": choice(of: EntryReading.Time.Part.self),
        "clock": text,
        "half": choice(of: EntryReading.Time.Half.self),
    ])
    let food = ##"{"$ref":"#/$defs/food"}"##

    let answer = object([
        "safety": choice(of: EntryReading.Safety.self),
        "situation": choice(of: EntryReading.Situation.self),
        "question": choice(of: EntryReading.Question.self),
        "in_english": yesOrNo,
        "health_notes": list(of: choice(of: EntryReading.HealthNote.self)),
        "about_section": choice(of: ["none"] + sections),
        "meals": list(
            of: object([
                "dish": text,
                "dish_is_plural": yesOrNo,
                "time": time,
                "foods": list(of: object(["words": text, "food": food])),
            ])),
        "feelings": list(
            of: object([
                "words": text,
                "kind": choice(of: EntryReading.Feeling.Kind.self),
                "meal": wholeNumber,
                "time": time,
            ])),
        "claims": list(
            of: object(["words": text, "food": food, "says_avoid": yesOrNo, "about_dieting": yesOrNo])),
    ])

    let foodIDs = choice(of: foods.map(\.id) + ["unknown"])
    return String(answer.dropLast()) + #","$defs":{"food":\#(foodIDs)}}"#
}

private let text = #"{"type":"string"}"#
private let yesOrNo = #"{"type":"boolean"}"#
private let wholeNumber = #"{"type":"integer"}"#

private func list(of item: String) -> String {
    #"{"type":"array","items":\#(item)}"#
}

private func choice(of values: [String]) -> String {
    #"{"type":"string","enum":[\#(values.map(quoted).joined(separator: ","))]}"#
}

private func choice<Value: CaseIterable & RawRepresentable<String>>(of type: Value.Type) -> String {
    choice(of: type.allCases.map(\.rawValue))
}

private func object(_ fields: KeyValuePairs<String, String>) -> String {
    let properties = fields.map { "\(quoted($0.key)):\($0.value)" }.joined(separator: ",")
    let names = fields.map { quoted($0.key) }.joined(separator: ",")
    return #"{"type":"object","properties":{\#(properties)},"required":[\#(names)],"additionalProperties":false}"#
}

/// A string as JSON, with its quotes and with everything inside escaped.
func quoted(_ string: String) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .withoutEscapingSlashes
    // Encoding a string can't fail.
    return String(decoding: try! encoder.encode(string), as: UTF8.self)
}
