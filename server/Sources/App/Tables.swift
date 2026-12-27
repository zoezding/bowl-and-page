import Logging
import PostgresMigrations
import PostgresNIO

/// Every change to the tables, the oldest first. The columns are explained in `architecture/data.md`.
///
/// A new change goes at the end, and only adds. Never edit one that has run online: it doesn't run
/// again, so the live site would keep the old tables.
let tableChanges = [
    TableChange(
        name: "invites, users, sessions and entries",
        statements: [
            """
            CREATE TABLE invites (
                id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
                code_hash bytea NOT NULL UNIQUE,
                name text NOT NULL,
                line text,
                foods text[] NOT NULL DEFAULT '{}',
                created_at timestamptz NOT NULL DEFAULT now()
            )
            """,
            // Someone who only answers questions may have no invite, and hasn't ticked anything yet.
            """
            CREATE TABLE users (
                id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
                invite_id uuid REFERENCES invites ON DELETE SET NULL,
                google_id text UNIQUE,
                email text,
                time_zone text NOT NULL,
                adult_at timestamptz,
                ai_consent_at timestamptz,
                created_at timestamptz NOT NULL DEFAULT now(),
                expires_at timestamptz,
                CONSTRAINT google_account_or_expires CHECK (num_nonnulls(google_id, expires_at) = 1)
            )
            """,
            "CREATE UNIQUE INDEX one_account_per_invite ON users (invite_id) WHERE google_id IS NOT NULL",
            """
            CREATE TABLE sessions (
                token_hash bytea PRIMARY KEY,
                user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
                expires_at timestamptz NOT NULL
            )
            """,
            // The server counts characters the way a browser does. That never gives less than this
            // count, so the database takes whatever the server let through.
            """
            CREATE TABLE entries (
                id uuid PRIMARY KEY,
                user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
                words text NOT NULL CONSTRAINT at_most_500_characters CHECK (char_length(words) <= 500),
                written_at timestamptz NOT NULL,
                time_zone text NOT NULL,
                day date NOT NULL
            )
            """,
            "CREATE INDEX entries_by_day ON entries (user_id, day)",
        ]
    )
]

/// Makes the changes this database doesn't have yet.
func setUpTables(
    in postgres: PostgresClient,
    changes: [TableChange] = tableChanges,
    logger: Logger
) async throws {
    let migrations = DatabaseMigrations()
    for change in changes {
        await migrations.add(change)
    }
    try await postgres.withTransaction(logger: logger) { connection in
        // postgres-migrations takes no lock of its own. With this one, a second server waits until
        // the first is done, and then finds nothing left to do. Any number will do, as long as every
        // server uses the same. The lock ends with the transaction, also after an error.
        let lock = try await connection.query("SELECT pg_advisory_xact_lock(1)", logger: logger)
        for try await _ in lock {}

        try await migrations.apply(
            client: postgres,
            // An older server leaves newer tables alone. Without this it wouldn't start on them, and
            // we couldn't go back to an earlier version.
            options: .ignoreUnknownMigrations,
            logger: logger,
            dryRun: false
        )
    }
}

/// One change: the name under which the database remembers it, and its SQL.
struct TableChange: DatabaseMigration {
    var name: String
    var statements: [PostgresQuery]

    func apply(connection: PostgresConnection, logger: Logger) async throws {
        for statement in statements {
            do {
                try await connection.query(statement, logger: logger)
            } catch let error as PSQLError {
                throw TableChangeFailed(change: name, code: error.serverInfo?[.sqlState] ?? "none")
            }
        }
    }

    /// We never undo a change, because that could delete what people wrote since.
    func revert(connection: PostgresConnection, logger: Logger) async throws {
        throw DatabaseMigrationError.cannotRevertMigration
    }
}

/// What the server says in its log when a change fails. PostgreSQL's own error can quote a whole row,
/// with what someone wrote, so only its code gets here.
struct TableChangeFailed: Error, CustomStringConvertible {
    var change: String
    var code: String

    var description: String {
        "The change \"\(change)\" failed with PostgreSQL error \(code). The log of the database says why."
    }
}
