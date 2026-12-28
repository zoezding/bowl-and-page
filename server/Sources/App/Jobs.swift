import Foundation
import Logging
import PostgresNIO
import ServiceLifecycle

/// Does its work again and again while the server runs. The first round of waiting comes before the work.
/// All jobs are listed in `architecture/jobs.md`.
struct Job: Service {
    var every: Duration
    var work: @Sendable () async -> Void

    func run() async {
        // When the server stops, the waiting ends with an error, and there is nothing left to do.
        try? await cancelWhenGracefulShutdown {
            while true {
                try await Task.sleep(for: every)
                await work()
            }
        }
    }
}

/// Deletes everyone whose seven days are over, with all that is theirs, the sign-ins of browsers that
/// haven't come back for 30 days, and the links to our bot that nobody used. The invites stay, so their
/// links start over.
///
/// This is for everyone at once and shows nobody anything, so it names no user. The site goes on when
/// it fails, and the next try comes an hour later.
func deleteWhatRanOut(in postgres: PostgresClient, at now: Date = .now, logger: Logger) async {
    do {
        let users = try await postgres.query(
            "DELETE FROM users WHERE expires_at <= \(now) RETURNING 1", logger: logger
        ).collect()
        let sessions = try await postgres.query(
            "DELETE FROM sessions WHERE expires_at <= \(now) RETURNING 1", logger: logger
        ).collect()
        let links = try await postgres.query(
            "DELETE FROM telegram_links WHERE code_expires_at <= \(now) RETURNING 1", logger: logger
        ).collect()
        logger.info(
            "Deleted what ran out",
            metadata: ["users": "\(users.count)", "sessions": "\(sessions.count)", "links": "\(links.count)"]
        )
    } catch {
        logger.error("Could not delete what ran out", metadata: ["code": "\(code(of: error))"])
    }
}

/// Tells Zoe when Claude cost a lot more yesterday than on any of the seven days before. One of those is always a
/// Monday, when the summaries are written. She hears it because it is an error in the log.
///
/// It looks every hour and at every start, and only whoever marks the day tells her. A day ends at
/// midnight in UTC, like on Claude's bill.
func lookAtTheCost(in postgres: PostgresClient, at now: Date = .now, logger: Logger) async {
    let yesterday = day(of: now.addingTimeInterval(-24 * 60 * 60), in: .gmt)
    do {
        let row = try await postgres.query(
            """
            UPDATE usage SET looked_at = \(now) WHERE day = \(yesterday)::date AND looked_at IS NULL
            RETURNING microdollars, (
              SELECT coalesce(max(microdollars), 0)::bigint FROM usage AS before
              WHERE before.day BETWEEN usage.day - 7 AND usage.day - 1
            )
            """,
            logger: logger
        ).collect().first
        guard let (cost, dearest) = try row?.decode((Int, Int).self) else { return }
        // Below ten cents a day, it stays far away from the limit of the month.
        guard cost > 3 * dearest, cost > 100_000 else { return }
        func dollars(_ millionths: Int) -> String {
            String(format: "US$%.2f", Double(millionths) / 1_000_000)
        }
        logger.error(
            "Claude cost a lot more than usual",
            metadata: ["day": "\(yesterday)", "cost": "\(dollars(cost))", "most in the week before": "\(dollars(dearest))"]
        )
    } catch {
        logger.error("Could not look at what Claude cost", metadata: ["code": "\(code(of: error))"])
    }
}

/// PostgreSQL's own error can quote a whole row, so the log only gets its code.
private func code(of error: any Error) -> String {
    (error as? PSQLError)?.serverInfo?[.sqlState] ?? "none"
}
