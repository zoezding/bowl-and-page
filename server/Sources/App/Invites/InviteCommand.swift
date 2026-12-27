import Configuration
import Foundation
import Logging
import PostgresNIO

/// Makes an invite, and answers with its link.
///
///     swift run --package-path server App invite "Ming" --line "You always get the noodles." --foods noodles,eggs
///
/// On the live site it runs in the App Platform console, as `./App invite "Ming"`.
func makeInvite(_ arguments: [String], config: ConfigReader) async throws -> String {
    let content = URL(filePath: config.string(forKey: "content.path", default: "content"))
    let table = try JSONDecoder().decode(
        [TableFood].self,
        from: Data(contentsOf: content.appending(path: "table.json"))
    )
    let invite = try Invite(arguments: arguments, table: table.map(\.id))
    let code = InviteCode()

    let logger = {
        var logger = Logger(label: "bowl-and-page")
        logger.logLevel = .warning
        return logger
    }()
    let postgres = PostgresClient(
        configuration: try databaseConfiguration(from: config.scoped(to: "database")),
        backgroundLogger: logger
    )
    try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { await postgres.run() }
        defer { group.cancelAll() }
        guard await canReach(postgres, logger: logger) else {
            throw DatabaseNotThere()
        }
        try await setUpTables(in: postgres, logger: logger)
        try await postgres.save(invite, under: code, logger: logger)
    }

    return """
        \(siteAddress(from: config))/invite/\(code.text)

        Send it to \(invite.name) yourself. Whoever has it can read the name and the line, so keep \
        private things out of them. We only keep a hash of it, so this is the one time you see it.
        """
}

/// Where links lead, without a slash at the end. The image sets it to https://bowlandpage.com.
func siteAddress(from config: ConfigReader) -> String {
    config.string(forKey: "site.address", default: "http://localhost:8080")
}

/// One food on the table of the home page.
private struct TableFood: Decodable {
    var id: String
}

extension Invite {
    /// Reads what comes after `invite`. `table` has the ids of the foods on the home page.
    init(arguments: [String], table: [String]) throws {
        var rest = arguments[...]
        name = rest.popFirst()?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty, !name.hasPrefix("--") else {
            throw InviteMistake(description: "Who is it for? For example: \(Self.example)")
        }
        while let option = rest.popFirst() {
            guard ["--line", "--foods"].contains(option), let value = rest.popFirst() else {
                throw InviteMistake(
                    description: "I don't understand \"\(option)\". Put quotes around words that belong together: \(Self.example)"
                )
            }
            if option == "--line" {
                line = value
            } else {
                foods = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            }
        }
        guard name.count <= Self.longestName, (line ?? "").count <= Self.longestLine else {
            throw InviteMistake(
                description: """
                    The name tag has room for \(Self.longestName) characters in the name and \
                    \(Self.longestLine) in the line.
                    """
            )
        }
        if let unknown = foods.first(where: { !table.contains($0) }) {
            throw InviteMistake(
                description: "\"\(unknown)\" isn't on the table. These are: \(table.joined(separator: ", "))."
            )
        }
        guard foods.count <= 4, Set(foods).count == foods.count else {
            throw InviteMistake(description: "Up to four foods, each one once.")
        }
    }

    // What fits on the plate of a phone, tried out in the browser.
    private static let longestName = 24
    private static let longestLine = 120
    private static let example = #"invite "Ming" --line "You always get the noodles." --foods noodles,eggs"#
}

/// Something in the command that Zoe can put right. No invite was made.
struct InviteMistake: Error, CustomStringConvertible {
    var description: String
}
