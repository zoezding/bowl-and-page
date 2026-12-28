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
    ),
    TableChange(
        name: "what Claude finds in an entry, and what it costs",
        statements: [
            // The table is also the queue. Entries from before this change wait in it like new ones.
            // `give_up_at` comes with the first try, and the rest once the entry is sorted.
            """
            ALTER TABLE entries
                ADD COLUMN state text NOT NULL DEFAULT 'waiting'
                    CONSTRAINT known_state CHECK (state IN ('waiting', 'sorted', 'given_up')),
                ADD COLUMN tries int NOT NULL DEFAULT 0,
                ADD COLUMN next_try_at timestamptz NOT NULL DEFAULT now(),
                ADD COLUMN give_up_at timestamptz,
                ADD COLUMN in_english boolean,
                ADD COLUMN safety text,
                ADD COLUMN prompt_version text
            """,
            "CREATE INDEX entries_to_sort ON entries (next_try_at) WHERE state = 'waiting'",
            // `position` is the place in the sentence, counting from 1.
            """
            CREATE TABLE meals (
                id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
                entry_id uuid NOT NULL REFERENCES entries ON DELETE CASCADE,
                position int NOT NULL,
                dish text NOT NULL,
                dish_is_plural boolean NOT NULL,
                eaten_at timestamptz NOT NULL,
                time_zone text NOT NULL,
                day date NOT NULL,
                UNIQUE (entry_id, position)
            )
            """,
            // No `food` means that it is undecided. No `starts_at` means that its words aren't in the entry.
            """
            CREATE TABLE meal_foods (
                meal_id uuid NOT NULL REFERENCES meals ON DELETE CASCADE,
                position int NOT NULL,
                food text,
                words text NOT NULL,
                starts_at int,
                PRIMARY KEY (meal_id, position)
            )
            """,
            // The meal can be one of an earlier entry. When that goes, the feeling stays.
            """
            CREATE TABLE feelings (
                entry_id uuid NOT NULL REFERENCES entries ON DELETE CASCADE,
                position int NOT NULL,
                meal_id uuid REFERENCES meals ON DELETE SET NULL,
                kind text NOT NULL,
                words text NOT NULL,
                felt_at timestamptz NOT NULL,
                time_zone text NOT NULL,
                day date NOT NULL,
                PRIMARY KEY (entry_id, position)
            )
            """,
            """
            CREATE TABLE claims (
                entry_id uuid NOT NULL REFERENCES entries ON DELETE CASCADE,
                position int NOT NULL,
                food text,
                words text NOT NULL,
                says_avoid boolean NOT NULL,
                about_dieting boolean NOT NULL,
                PRIMARY KEY (entry_id, position)
            )
            """,
            """
            CREATE TABLE health_notes (
                entry_id uuid NOT NULL REFERENCES entries ON DELETE CASCADE,
                kind text NOT NULL,
                PRIMARY KEY (entry_id, kind)
            )
            """,
            // For everyone together, so it knows nobody.
            """
            CREATE TABLE usage (
                day date PRIMARY KEY,
                calls int NOT NULL,
                microdollars bigint NOT NULL
            )
            """,
        ]
    ),
    TableChange(
        name: "whether they said that they ate it",
        statements: [
            // They tapped yes under "Did you eat this?". Claude can't tell that from the words.
            "ALTER TABLE entries ADD COLUMN ate_it boolean NOT NULL DEFAULT false"
        ]
    ),
    TableChange(
        name: "what follows when an entry sounds serious",
        statements: [
            "ALTER TABLE entries ADD COLUMN sorted_at timestamptz",
            // Badges and questions stay stopped until the person turns them on again.
            "ALTER TABLE users ADD COLUMN badges_stopped_at timestamptz",
        ]
    ),
    TableChange(
        name: "the badge an entry brings, and answers",
        statements: [
            // While a badge is in pencil, only its entry knows about it. So it goes with the entry.
            // `badge_food` is the food that brought it, if one did.
            "ALTER TABLE entries ADD COLUMN badge text, ADD COLUMN badge_food text",
            // The ones that are coloured in, with the day on the stamp. They stay when the entry goes.
            """
            CREATE TABLE user_badges (
                user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
                badge text NOT NULL,
                day date NOT NULL,
                entry_id uuid REFERENCES entries ON DELETE SET NULL,
                PRIMARY KEY (user_id, badge)
            )
            """,
            // Right and wrong ones. An answer can quote the entry, so it goes with it.
            """
            CREATE TABLE answers (
                id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
                user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
                entry_id uuid REFERENCES entries ON DELETE CASCADE,
                badge text NOT NULL,
                choice text NOT NULL,
                is_right boolean NOT NULL,
                answered_at timestamptz NOT NULL
            )
            """,
        ]
    ),
    TableChange(
        name: "questions about their own words",
        statements: [
            // As it was asked, with its choices. Without one, the badge has the question of the book.
            "ALTER TABLE entries ADD COLUMN own_question jsonb",
            // `question` is an id such as `iron-book`, and only older answers have none. Without a
            // choice, they skipped the question.
            "ALTER TABLE answers ADD COLUMN question text, ALTER COLUMN choice DROP NOT NULL",
        ]
    ),
    TableChange(
        name: "when they usually eat",
        statements: [
            // Empty until they say so in Settings.
            "ALTER TABLE users ADD COLUMN breakfast time, ADD COLUMN lunch time, ADD COLUMN dinner time"
        ]
    ),
    TableChange(
        name: "what they change about an entry",
        statements: [
            // Empty until they do. `words` always stay as they were.
            """
            ALTER TABLE entries
                ADD COLUMN edited_words text
                    CONSTRAINT edited_at_most_500_characters CHECK (char_length(edited_words) <= 500),
                ADD COLUMN chosen_at timestamptz,
                ADD COLUMN chosen_day date
            """
        ]
    ),
    TableChange(
        name: "whether Zoe heard what a day cost",
        statements: [
            // So she hears it once, however often the server starts.
            "ALTER TABLE usage ADD COLUMN looked_at timestamptz"
        ]
    ),
    TableChange(
        name: "when a badge was coloured in",
        statements: [
            // `day` is on the stamp. This is for their order, because several can be from one day.
            "ALTER TABLE user_badges ADD COLUMN coloured_at timestamptz NOT NULL DEFAULT now()"
        ]
    ),
    TableChange(
        name: "food badges",
        statements: [
            // A food badge has no question, so it is in colour from the start. Its `day` is the one they
            // wrote the entry.
            """
            ALTER TABLE user_badges ADD COLUMN kind text NOT NULL DEFAULT 'knowledge'
                CONSTRAINT known_kind CHECK (kind IN ('knowledge', 'food'))
            """,
            // For "20 more to learn from this bowl". Only the first entry of a diary has it.
            "ALTER TABLE entries ADD COLUMN more_to_learn int",
        ]
    ),
    TableChange(
        name: "foods they don't eat",
        statements: [
            // Not in `user_badges`, because a row there is a badge they have. If they write one of these all the
            // same, they get its badge.
            "ALTER TABLE users ADD COLUMN foods_left_out text[] NOT NULL DEFAULT '{}'"
        ]
    ),
    TableChange(
        name: "the chapter challenges and their stamps",
        statements: [
            // `questions` are ids. `answers` says for each one they answered whether that was right, and
            // `earned_with` is the last five that earned the stamp. The last five columns are empty until they
            // press it.
            """
            CREATE TABLE page_stamps (
                user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
                chapter int NOT NULL,
                questions text[] NOT NULL,
                answers boolean[] NOT NULL DEFAULT '{}',
                earned_with boolean[],
                force double precision,
                angle double precision,
                across double precision,
                down double precision,
                stamped_on date,
                PRIMARY KEY (user_id, chapter)
            )
            """
        ]
    ),
    TableChange(
        name: "the margin",
        statements: [
            // Every badge that fits an entry, with the food that does: `{"iron": "beef", "the-route": null}`.
            "ALTER TABLE entries ADD COLUMN fits jsonb",
            """
            CREATE TABLE user_sections (
              user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
              section text NOT NULL,
              note text NOT NULL CONSTRAINT note_at_most_500_characters CHECK (char_length(note) <= 500),
              changed_at timestamptz NOT NULL,
              PRIMARY KEY (user_id, section)
            )
            """,
        ]
    ),
    TableChange(
        name: "the hidden badges",
        statements: [
            """
            ALTER TABLE user_badges DROP CONSTRAINT known_kind,
              ADD CONSTRAINT known_kind CHECK (kind IN ('knowledge', 'food', 'hidden'))
            """
        ]
    ),
    TableChange(
        name: "the question that stays in Today",
        statements: [
            // The Monday of the week that asks it.
            "ALTER TABLE users ADD COLUMN question_kept_from date"
        ]
    ),
    TableChange(
        name: "our bot in Telegram",
        statements: [
            // First the code of a link, and once they pressed Start, the number of their chat.
            """
            CREATE TABLE telegram_links (
              user_id uuid PRIMARY KEY REFERENCES users ON DELETE CASCADE,
              code_hash bytea UNIQUE,
              code_expires_at timestamptz,
              chat bigint UNIQUE,
              CONSTRAINT code_or_chat CHECK (num_nonnulls(code_hash, chat) = 1)
            )
            """,
            // When they pressed “Not now” under the line in Today that suggests it.
            "ALTER TABLE users ADD COLUMN telegram_line_closed_at timestamptz",
        ]
    ),
    TableChange(
        name: "the weeks in Claude's words",
        statements: [
            // Whoever makes the row asks Claude. Until its text is there, `words` is empty.
            """
            CREATE TABLE weekly_summaries (
              user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
              monday date NOT NULL,
              words text,
              asked_at timestamptz NOT NULL,
              thrown_away integer NOT NULL DEFAULT 0,
              PRIMARY KEY (user_id, monday)
            )
            """
        ]
    ),
    TableChange(
        name: "the summary in Telegram",
        statements: [
            // Whoever fills this in sends the message.
            "ALTER TABLE weekly_summaries ADD COLUMN sent_at timestamptz",
            // Without Claude, a row only says that the message was sent.
            "ALTER TABLE weekly_summaries ALTER COLUMN asked_at DROP NOT NULL",
        ]
    ),
    TableChange(
        name: "entries from our bot in Telegram",
        statements: [
            // `message_to_answer` is the number of their message in the chat, until the bot has said what came of it.
            """
            ALTER TABLE entries
              ADD COLUMN from_telegram boolean NOT NULL DEFAULT false,
              ADD COLUMN message_to_answer bigint
            """,
            "CREATE INDEX entries_to_answer ON entries (written_at) WHERE message_to_answer IS NOT NULL",
        ]
    ),
    TableChange(
        name: "the last /undo in Telegram",
        statements: [
            // The number of their message. Telegram can send it twice, and then the entry before it has to stay.
            "ALTER TABLE telegram_links ADD COLUMN last_undo bigint"
        ]
    ),
    TableChange(
        name: "questions at mealtimes",
        statements: [
            // The bot asks once whether to turn them on, and until then they are off. All of it goes when they
            // disconnect.
            """
            ALTER TABLE telegram_links
              ADD COLUMN questions_offered_at timestamptz,
              ADD COLUMN mealtime_questions_since timestamptz,
              ADD COLUMN meals_not_asked text[] NOT NULL DEFAULT '{}'
            """,
            // Which meal it asked about, and the number of that message.
            """
            CREATE TABLE bot_prompts (
              user_id uuid NOT NULL REFERENCES telegram_links ON DELETE CASCADE,
              day date NOT NULL,
              meal text NOT NULL CONSTRAINT known_meal CHECK (meal IN ('breakfast', 'lunch', 'dinner')),
              asked_at timestamptz NOT NULL,
              message bigint,
              PRIMARY KEY (user_id, day, meal)
            )
            """,
            // What an entry answers: the meal, and when that was. The time goes once they choose one themselves.
            "ALTER TABLE entries ADD COLUMN asked_meal text, ADD COLUMN asked_time timestamptz",
        ]
    ),
    TableChange(
        name: "questions after a meal",
        statements: [
            "ALTER TABLE telegram_links ADD COLUMN after_meal_questions_since timestamptz",
            // `eaten_at` is when they had the meal, if the bot asked how it sat. It can ask that too about a meal that
            // it has asked about before.
            "ALTER TABLE bot_prompts ADD COLUMN eaten_at timestamptz, DROP CONSTRAINT bot_prompts_pkey",
            "CREATE UNIQUE INDEX one_of_each_kind ON bot_prompts (user_id, day, meal, (eaten_at IS NULL))",
            // The same time, in the answer.
            "ALTER TABLE entries ADD COLUMN asked_after timestamptz",
        ]
    ),
    TableChange(
        name: "the email on Mondays",
        statements: [
            // Since when they get it, and the key in the link that stops it. The key stays when they turn it off.
            "ALTER TABLE users ADD COLUMN monday_email_since timestamptz, ADD COLUMN monday_email_key text UNIQUE",
            // Whoever fills this in sends the email.
            "ALTER TABLE weekly_summaries ADD COLUMN emailed_at timestamptz",
        ]
    ),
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
