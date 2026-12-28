import EntryReader
import Foundation
import Logging
import PostgresNIO

extension PostgresClient {
    /// Adds an answer of Claude to the day. That is for everyone together, so it names no user.
    func count(_ microdollars: Int, at now: Date, logger: Logger) async {
        do {
            try await query(
                """
                INSERT INTO usage (day, calls, microdollars)
                VALUES (\(day(of: now, in: .gmt))::date, 1, \(microdollars))
                ON CONFLICT (day) DO UPDATE SET calls = usage.calls + 1,
                  microdollars = usage.microdollars + excluded.microdollars
                """,
                logger: logger
            )
        } catch {
            // What the answer is for matters more.
            logger.error("Could not count what Claude cost", metadata: ["why": "\(nameForLog(error))"])
        }
    }
}

/// Never more than the kind of error. The message of Claude or PostgreSQL can quote what someone wrote.
func nameForLog(_ error: any Error) -> String {
    switch error {
    case ReadingError.refusedRequest(let status, _, let code):
        "Claude answered \(status)" + (code.map { ", \($0)" } ?? "")
    case let error as ReadingError: error.description
    case let error as PostgresTransactionError: error.closureError.map(nameForLog) ?? "PostgresTransactionError"
    case let error as PSQLError: "PostgreSQL error \(error.serverInfo?[.sqlState] ?? "without a code")"
    default: "\(type(of: error))"
    }
}
