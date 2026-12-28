import EntryReader
import Foundation
import Logging
import PostgresNIO

/// What Claude costs, for everyone together. Once the month's money is used up, nobody asks Claude any more until
/// the next month: entries wait, and weeks have our own sentences. The limit at Anthropic is higher, and only there
/// in case this one fails.
struct ClaudeBudget: Sendable {
    var postgres: PostgresClient
    /// In US dollars. A month ends at midnight in UTC, like on Claude's bill.
    var perMonth: Int
    var logger: Logger

    private var most: Int { perMonth * 1_000_000 }

    /// False when the database doesn't say. What we ask Claude for matters more, and Anthropic has a limit too.
    func isUsedUp(at now: Date) async -> Bool {
        do {
            return try await postgres.query(
                """
                SELECT coalesce(sum(microdollars), 0) >= \(most) FROM usage
                WHERE day >= date_trunc('month', \(day(of: now, in: .gmt))::timestamp)::date
                """,
                logger: logger
            ).collect()[0].decode(Bool.self)
        } catch {
            if !Task.isCancelled {
                logger.error("Could not see what Claude cost this month", metadata: ["why": "\(nameForLog(error))"])
            }
            return false
        }
    }

    /// Adds an answer of Claude to its day. Zoe hears about the one that uses up the month's money.
    func count(_ microdollars: Int, at now: Date) async {
        do {
            // Two at once wait for each other at the row of the day, so only one of them crosses the line.
            let spent = try await postgres.query(
                """
                INSERT INTO usage AS today (day, calls, microdollars)
                VALUES (\(day(of: now, in: .gmt))::date, 1, \(microdollars))
                ON CONFLICT (day) DO UPDATE SET calls = today.calls + 1,
                  microdollars = today.microdollars + excluded.microdollars
                RETURNING (today.microdollars + (
                  SELECT coalesce(sum(before.microdollars), 0) FROM usage AS before
                  WHERE before.day >= date_trunc('month', today.day::timestamp)::date AND before.day < today.day
                ))::bigint
                """,
                logger: logger
            ).collect()[0].decode(Int.self)
            if spent >= most, spent - microdollars < most {
                logger.error("Claude's money for this month is used up", metadata: ["limit": "US$\(perMonth)"])
            }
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
