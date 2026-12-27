/// Turns the sentence someone wrote into meals, feelings and claims.
///
/// The server only knows this protocol, so the model behind it can change.
public protocol EntryReader: Sendable {
    /// Which model reads with which instructions. We save it with every entry.
    var version: String { get }

    /// `spent` hears what an answer cost, in millionths of a US dollar, also when it's of no use to us.
    func read(_ entry: String, spent: @Sendable (Int) async -> Void) async throws -> EntryReading
}

extension EntryReader {
    public func read(_ entry: String) async throws -> EntryReading {
        try await read(entry, spent: { _ in })
    }
}

/// One line of `content/foods.json`.
public struct KnownFood: Codable, Sendable {
    public var id: String
    public var name: String
    public var also: [String]?
}
