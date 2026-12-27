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

/// Deletes everyone whose seven days are over, with all that is theirs, and the sign-ins of browsers
/// that haven't come back for 30 days. The invites stay, so their links start over.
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
        logger.info(
            "Deleted what ran out",
            metadata: ["users": "\(users.count)", "sessions": "\(sessions.count)"]
        )
    } catch {
        // PostgreSQL's own error can quote a whole row, so the log only gets its code.
        let code = (error as? PSQLError)?.serverInfo?[.sqlState] ?? "none"
        logger.error("Could not delete what ran out", metadata: ["code": "\(code)"])
    }
}
