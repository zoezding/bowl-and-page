# Data

17 tables. All but `Usage`, which knows nobody, hang on `User`. So deleting an account deletes everything.

We write SQL by hand with [PostgresNIO](https://github.com/vapor/postgres-nio), without an ORM. [How tables change](#changing-the-tables) is further down.

The names below are the ones we use when we talk about them. In SQL they are plural and lower case: `UserBadge` is `user_badges`.

| Table | What it holds | Step |
| --- | --- | --- |
| `User` | Google account ID, email, time zone, mealtimes, whether the Telegram suggestion was put away, and since when they get the email on Mondays. The day they confirmed being 18 and the day they agreed to the AI. Whether badges are stopped, and since when. The foods they marked “I don’t eat this”, and the week whose question they keep in Today. Someone who isn't signed in also has a date to expire | 0 |
| `Session` | The hash of a sign-in cookie, and when it runs out | 0 |
| `Invite` | The hash of the code, who it's for, the line for them, four foods, and the `User` it connected to | 0 |
| `Entry` | The original words and their id. The knowledge badge it brought, if any, and every section it fits. Whether they came from the page or Telegram, and which question of the bot they answer. The language and the safety result. Its state, how often we tried, when to try next and when to give up. The day in their time zone, and which version of the prompt read it | 0, sorting from 1 |
| `Meal` | Its `Entry`, the dish, when it was eaten, and the time zone at that moment | 1 |
| `MealFood` | One food in a meal: its id, the word in the entry, where that word starts, and whether it's still undecided | 1 |
| `Feeling` | The words, the kind, the time, and the meal it belongs to | 1 |
| `Claim` | The words, the food it's about, and whether it tells people to avoid it | 1 |
| `HealthNote` | A condition or medicine someone mentioned, and the entry it came from. Some questions then [only use the example](../product/privacy-and-safety.md#safety) | 1 |
| `UserBadge` | One row for each badge they have. For a knowledge badge: the day they got it right, which is the date on the stamp, and the entry that brought it, if one did. | The small slice, food badges in 2 |
| `Answer` | Which question, which wrong choices they made, and whether they got it right, skipped it or left | The small slice |
| `UserSection` | What they wrote in the margin of a section | 2 |
| `PageStamp` | Which chapter challenges they passed. For one that is still going, its questions and how far they are. How the big stamp was pressed, as four numbers: force, angle, and place across and down. Also whether a passed one still waits to be pressed | 2 |
| `WeeklySummary` | Which week, the text Claude wrote, when we asked for it, how many texts we threw away, when our bot sent the summary, and when the email went out. The facts aren't in it, because [code works them out each time](../product/week.md#what-code-says-about-a-week) | 5 |
| `TelegramLink` | The hash of the one-time code and when it runs out, and once they pressed Start, the number of their chat instead. Since when the bot asks at mealtimes and after a meal, if it does, and about which mealtimes | 4 |
| `BotPrompt` | Which meal the bot asked about on which day, and whether it asked what it was or how it sat. So it asks each of the two once for a meal. It hangs on `TelegramLink` | 4 |
| `Usage` | How often we called the AI each day and what it cost. No content | 1 |

Two things that look like tables are not:

- **Badges, sections, questions and foods are files** in [`content/`](content-files.md).
- **There is no table for trials.** Someone who isn't signed in is a `User` without a Google account who expires after seven days. That way nothing has to be moved when they sign in.

## The first four tables

Step 0 makes these. An `invites` row stands for a link, `users` for a person, `sessions` for a browser, and `entries` for what they wrote.

| Table | Columns |
| --- | --- |
| `invites` | `id`, `code_hash` (unique), `name`, `line`, `foods`, `created_at` |
| `users` | `id`, `invite_id`, `google_id` (unique), `email`, `time_zone`, `adult_at`, `ai_consent_at`, `created_at`, `expires_at` |
| `sessions` | `token_hash`, `user_id`, `expires_at` |
| `entries` | `id`, `user_id`, `words`, `written_at`, `time_zone`, `day` |

- **What may be empty in `users`:** `invite_id`, for whoever came without one. The two ticks, until their first entry, as for [someone who only answers in the book](sign-in.md#the-trial). `google_id` and `email` until they sign in, and `expires_at` after that.
- **When an account is deleted,** the user, their sessions and entries and their invite go in one transaction. A trial on the same invite, in another browser, stays until its date, without the invite.
- **When a trial runs out,** the user, their sessions and entries go. The invite stays, so the link starts over.
- **A trial entry locks its invite while it is saved,** so two at once can't make four. Once the site is open to everyone, it locks its `users` row.
- **The three entries belong to the invite,** and are counted over everyone on trial with it. Each browser is a user of its own, and only sees what it wrote. Once the site is open to everyone, [each browser has three](sign-in.md#once-the-site-is-open-to-everyone).

## The next six tables

Step 1 makes these, for what Claude finds in an entry.

| Table | Columns |
| --- | --- |
| `meals` | `id`, `entry_id`, `position`, `dish`, `dish_is_plural`, `eaten_at`, `time_zone`, `day` |
| `meal_foods` | `meal_id`, `position`, `food`, `words`, `starts_at` |
| `feelings` | `entry_id`, `position`, `meal_id`, `kind`, `words`, `felt_at`, `time_zone`, `day` |
| `claims` | `entry_id`, `position`, `food`, `words`, `says_avoid`, `about_dieting` |
| `health_notes` | `entry_id`, `kind` |
| `usage` | `day`, `calls`, `microdollars`, `looked_at` |

`entries` becomes the queue. It gets `state`, `tries`, `next_try_at` and `give_up_at`, and what Claude says about the whole entry: `in_english`, `safety` and `prompt_version`.

- **`position` is the place in the sentence,** counting from 1. `starts_at` is where the word begins, in UTF-16.
- **What may be empty:** `food`, while it's undecided. `starts_at`, when the words aren't in the entry. `meal_id`, for a feeling that stands alone, or once its meal is gone.
- **`state` is `waiting`, `sorted` or `given_up`.** Entries from before step 1 wait like new ones. `give_up_at` comes with the first try, so waiting for step 1 doesn't count.
- **`tries` is also the number of the claim.** Whoever [claims an entry](entry-flow.md#rules) raises it, and only saves what Claude found while it is still the same.
- **`prompt_version` is the model and the start of a hash** over everything we send with each entry. So it changes by itself when the instructions or the food table do.
- **`ate_it`** is true after “Yes, save it”. A later change added it.
- **`sorted_at`** says when Claude was done. When that is only the next day, a [safety message](../product/safety-messages.md) still shows on that day.
- **`badges_stopped_at` in `users`** is when someone first wrote about barely eating. While it holds a time, nothing brings a badge or a question. Settings empties it, and "Undo" there puts the same time back.
- **`breakfast`, `lunch` and `dinner` in `users`** are empty until someone changes them in Settings. Then ["lunch"](../product/entries.md) without a time is that time. Task 0.14c added them.
- **`question_kept_from` in `users`** is the Monday of the week whose [question stays in Today](../product/week.md#the-question-in-today). It only counts while that is last week, so nobody has to empty it. Task 5.4a added it.
- **A health detail is there once for each entry that mentions it.** It goes when the last of them goes.
- **A `day` in `usage` ends at midnight in UTC,** like on Claude's bill. `microdollars` are millionths of a US dollar, worked out from the tokens of each answer. `looked_at` is when the server [looked at that day](jobs.md). Task 1.10 added it.
- **`day` is the day it was eaten or felt.** The one in `entries` is the day it was written.

## Badges and answers

Task S.2 makes these.

| Table | Columns |
| --- | --- |
| `user_badges` | `user_id`, `badge`, `kind`, `day`, `entry_id`, `coloured_at` |
| `answers` | `id`, `user_id`, `entry_id`, `badge`, `question`, `choice`, `is_right`, `answered_at` |

- **`badge` in `entries`** is the one it brought, and `badge_food` the food that did. While a badge is in pencil, it only stands there.
- **`user_badges` holds the ones that are coloured in.** `day` is the date on the stamp, where they were, and a second right answer doesn't change it. `coloured_at` is only for their order, and task 2.9a added it. `entry_id` is the entry with the question they answered, or for an answer in the book the latest one that brought the badge. It is empty when none did.
- **`kind` in `user_badges`** is `knowledge`, `food` or `hidden`. A food badge has no question, so it is in colour from the start. Its `entry_id` is the entry that brought it, and its `day` the one they wrote that entry on, which is what [three a day](../product/badges.md#how-to-earn-a-knowledge-badge) counts. Task 2.12a added it.
- **A [hidden badge](badge-engine.md#hidden-badges)** has the day it came as its `day`, and as its `entry_id` the entry that was just sorted or changed, if there was one. Task 5.6 added the third `kind`.
- **`foods_left_out` in `users`** are the foods they marked “I don’t eat this”. It isn't a row in `user_badges`, because a row there is a badge they have. If they write such a food all the same, it brings its badge like any other. Task 2.12b added it.
- **`more_to_learn` in `entries`** is the number in “20 more to learn from this bowl”. Only the first entry of a diary gets one, and the page shows it until there is a second. Task 2.12a added it.
- **What still waits isn't saved anywhere.** It is every `badge` in `entries` that isn't in `user_badges`. A badge in pencil [can come back](../product/badge-rules.md#one-list-from-top-to-bottom), so several entries can have the same one, and then the latest counts.
- **`own_question` in `entries`** is the question about their own words, as it was asked, with its choices as JSON. It quotes the entry, so it goes when the entry goes. Without one, the badge asks the question of the book. Task S.3 added it.
- **`answers` holds every choice in Today and in the chat,** right or wrong. One in the book isn't saved, only the badge it colours in. Without a `choice`, they skipped the question. `question` is its id, such as `iron-own`, `iron-book` or `iron-1`, and older answers have none.
- **Which question is up next follows from the answers.** After a wrong or skipped one, it's the next spare one of that section, then the one of the book, and then the one from longest ago. That goes for every entry that brought the badge. Only the one about their own words is new with each entry.
- **When an entry is undone,** its answers go with it. A coloured badge stays, without its entry.

## The chapter challenges

Task 2.16 makes `page_stamps`, with a row for each chapter whose challenge someone started: `user_id`, `chapter`, `questions`, `answers`, `earned_with`, `force`, `angle`, `across`, `down`, `stamped_on`.

- **`questions` are the ids of the five it asks,** and `answers` says for each one they answered whether it was right. So the next question is the one after the last answer, on any device. A new challenge starts both over.
- **`earned_with` are the answers that earned the stamp,** the latest time that four were right. While it is there without a `force`, the stamp waits to be pressed. A challenge that goes worse later changes neither.
- **The four numbers** always draw the same stamp. `stamped_on` is the day they pressed it, where they were, and pressing it again brings a new one.

## The margin

Task 2.13 makes `user_sections`, with a row for each section they wrote something in the margin of: `user_id`, `section`, `note`, `changed_at`. An emptied note has no row.

- **`fits` in `entries`** holds every badge that fits the entry, each with the food that does, such as `{"iron": "beef", "the-route": null}`. The [rules](badge-engine.md#what-goes-in-and-out) say so once, when the entry is sorted, so nobody has to ask them about a whole diary when a page opens. A later change to the list doesn't reach the entries from before.
- **It is empty** while an entry waits, when the entry sounds serious, and while badges are stopped. So those never stand in a margin.
- **The line leads to a day,** and that isn't always the date it names. “Slept badly after last night's dinner” was written today, and Today shows it with the dinner, on yesterday.

## The weeks in Claude's words

Task 5.3 makes `weekly_summaries`, with a row for each week that Claude was asked about: `user_id`, `monday`, `words`, `asked_at`, `thrown_away`. Task 5.4b added `sent_at`.

- **`words` is empty** until there is a text that [passed the check](ai.md#the-weekly-summary).
- **A row doesn't mean that the text shows.** Code checks it again each time, and shows our own sentences when it isn't true any more.
- **The text can quote what an entry calls a meal.** So undoing the entry, or changing its words, empties `words` and `asked_at` for the weeks its meals are in. The row stays, or our bot would send the summary twice.
- **`sent_at` is when our bot sent it,** and `emailed_at` when the email went out. A server fills it in before it sends, so only one of two does. Task 7.5 added the second one.

`monday_email_since` in `users` is when they turned on [the email on Mondays](../product/week.md#the-email-on-mondays), and empty while it is off. `monday_email_key` is the secret part of the link that stops it. We write it into every email, so the database has the key itself and not its hash. It can't do anything else, it stays the same for good, and the export leaves it out.

## The bot in Telegram

Task 4.2 makes `telegram_links`, with a row for each person who has a link or a connected chat: `user_id`, `code_hash`, `code_expires_at`, `chat`.

- **A row has a code or a chat, never both.** Pressing Start puts the number of the chat in the place of the hash, so a code works once.
- **A chat is there once,** so what someone writes always belongs to one diary. Disconnecting deletes the row.
- **`telegram_line_closed_at` in `users`** is when the line in Today went away, with “Not now” or because they connected.
- **`from_telegram` in `entries`** says that it came from the bot. Only the hidden badge Hello, bot asks for that. Task 4.3 added it, and the next one.
- **`last_undo` in `telegram_links`** is the number of their latest `/undo`. The numbers in a chat only go up, so a message that Telegram sends once more undoes nothing. Task 4.5 added it.
- **`message_to_answer` in `entries`** is the number of their message in the chat, until the bot has said what came of it. Whoever says it takes the number out first, so two servers don't both say it. The export leaves it out.

Task 4.6a makes `bot_prompts`, with a row for each question at a mealtime: `user_id`, `day`, `meal`, `asked_at`, `message`.

- **`mealtime_questions_since` in `telegram_links`** is when they turned the questions on, and empty while they are off. Nothing from before that time counts. `meals_not_asked` are the meals they turned off, and `questions_offered_at` is when the bot asked whether to turn them on.
- **Everything about the questions goes when they disconnect.** Whoever connects again starts without them.
- **`message` in `bot_prompts`** is the number of the question in the chat, so we know what a direct reply is about. The export leaves it out.
- **We don't save how many days they haven't answered.** Those are the days in `bot_prompts` without an entry after them.
- **`asked_meal` and `asked_time` in `entries`** are the meal that an answer is about, and the time of it. That time also stands in `chosen_at`, because "nothing" has no meal that could have one. Once they choose a time themselves, `asked_time` is empty.

Task 4.6b adds the questions after a meal.

- **`after_meal_questions_since` in `telegram_links`** is when they turned these on.
- **`eaten_at` in `bot_prompts`** is when they had the meal, and empty for a question at a mealtime.
- **`asked_after` in `entries`** is the same moment, in an answer to such a question. It finds the meal again when they change their words. `asked_time` and `chosen_at` stay empty, because the answer is about now.

## Changing the tables

The changes are a list in `server/Sources/App/Tables.swift`. When the server starts, and before it takes requests, [postgres-migrations](https://github.com/hummingbird-project/postgres-migrations) makes the ones this database doesn't have yet.

- **A new change goes at the end.** One that has run online doesn't run again, so write a new one instead of editing it.
- **A change only adds. The next release removes.** During a deploy, and after going back to an earlier version, an older server runs on newer tables. It leaves them alone.
- **One server at a time.** The library takes no lock, so we do. A second server waits until the first is done.
- **All or nothing.** If one part of a change fails, none of it stays, and the server doesn't start.
- **We never undo a change.** That could delete what people wrote since.

## What the database itself makes sure of

- A Google account ID appears once, and so does an invite code.
- A user has a Google account or a date to expire, never both and never neither.
- At most one user with a Google account points at an invite.
- The words of an entry are at most 500 characters.
- The id of an `Entry` appears once for each place it can come from.
- A person has at most one row in `UserBadge` for each badge.
- Deleting a `User` deletes everything that hangs on it.

## Rules

- **Undoing an entry** deletes the `Entry`. Its meals and its feelings go with it, and so does the food badge it brought, unless they have written something since. A coloured badge stays. The facts of a week aren't saved, so the entry is out of them at once. [Claude's text](#the-weeks-in-claudes-words) about that week goes too, and last week's is made again.
- **"In pencil" is not a row.** A knowledge badge without a row in `UserBadge` is in pencil. Which badges have come up is read from `Entry`.
- **Editing an entry** never changes the original words. The new ones are in `edited_words`, and everything we sorted out of the old ones goes. `chosen_at` and `chosen_day` are the time they chose. Badges they already have aren't taken back or picked again. If the entry brought no knowledge badge the first time, such as "Lunch", we pick once more after they fill it in. Task 1.8 added the three columns.
- **A time is saved twice:** the real moment, and the time zone at that moment. After someone moves to another time zone, an old breakfast is still a breakfast. After a flight to the west, an entry can be from tomorrow, and Today shows it until that day has come.
- **Never hand PostgreSQL a Swift `Date` for a calendar day.** PostgresNIO sends it as a moment, and that can be a day off. Send text such as `2026-12-24`, let the database turn it into a date, and keep a test that crosses midnight.
- **The export has whole rows,** so a new column is in it by itself. A new table needs a place in `DatabaseDiary.everything`, and a line in `LeavingTests`. Only what says nothing about them is left out: the hash of their invite, their sign-ins, when we try to sort an entry again, and when we asked for a summary.
- **Every query names its person.** Someone else's id answers `404`.
