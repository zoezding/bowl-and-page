# API

An address is written into `openapi.yaml` first, then the code on both sides. It comes in the task that builds it, because every address there needs an answer in Swift. Everything is under `/api`, except signing in, invites, the list for search engines, Telegram and the way out of our emails, which answer with pages and redirects or are called by others.

This is the whole plan. Once an address is in `openapi.yaml`, that file says exactly what goes in and out.

| Address | What it does | Step |
| --- | --- | --- |
| `GET /invite/{code}` | Opens an invite link | 0 |
| `GET /auth/google`, `GET /auth/google/callback` | Signs in | 0 |
| `GET /sitemap.xml` | Lists the pages that [search engines should know](front-end.md#without-javascript) | 7 |
| `POST /auth/logout` | Signs out | 0 |
| `GET /api/session` | Who this browser is: no invite, an invite, a seat that's taken, on trial, or signed in. The site asks this first and then decides which page to show. Also whether Today suggests Telegram | 0 |
| `GET`, `PATCH /api/settings` | Reads and changes settings, turns stopped badges back on, and shows and deletes the `HealthNote` rows. Says whether Telegram is connected, and puts away the line about it in Today. Turns the email on Mondays on and off, once the server can send any | 0 |
| `GET /api/export` | Downloads every record as JSON | 0 |
| `DELETE /api/account` | Deletes the account and every record | 0 |
| `POST /api/entries` | Writes an entry. `200` when it's sorted, or when it isn't saved and why. `202` while it's still being sorted | 0, sorted from 1 |
| `GET /api/days`, `GET /api/days/{date}` | Today, with the question they keep from last week, and the last three days with entries. For each entry: whether it still waits to be sorted, the badge it brought with its question, the food badge it brought with its small fact, a hidden badge or else the next page of the book when it brought neither, the drawings of its foods, and the message when it sounds serious. An older one comes by itself, when someone opens its address, and `404` when nothing was written that day | 0, older days in 2 |
| `PATCH`, `DELETE /api/entries/{id}` | Edits or undoes one entry. The page reads it from `GET /api/days` | 1 |
| `POST /api/answers` | Answers a question, from Today or from the book, and says whether it was right, with a hint. A right one colours the badge in, and says which day is on its stamp. From Today it names the entry that brought the badge, and then every choice is saved. From the book only the badge is, and someone's first one [makes their record](sign-in.md#the-trial). After a wrong answer they can choose again right away. Only someone who left after a wrong answer, or skipped the question, gets a different one the next time they ask for their days | The small slice, from the book in 2 |
| `GET /api/badges` | Which badges are coloured in, with their dates and what they wrote when each came, until which day they stay, which ones an entry brought that are still in pencil, the latest first, with the name of the meal, and which foods they don't eat. A hidden badge comes with its name and what it was for, and nothing says which ones are missing. The server leaves out [what is never quoted](../product/food-almanac.md#the-margin), so the page doesn't have to know those rules. The cover, the contents of each chapter and the back of the book all use it | 2 |
| `PATCH /api/badges/{id}` | Marks a food “I don’t eat this”, or takes that back. Only for someone who is signed in | 2 |
| `GET /api/foods` | The 36 foods at the back of the book, each with its small fact and the sections it turns up in. The same for everyone | 2 |
| `GET /api/foods/{id}` | The latest four days they wrote one of those foods, with their words. It leaves out the same things as `GET /api/badges` | 2 |
| `GET /api/chapters` | The six chapters, each with its opening and closing text and its sections in order. The same for everyone | 2 |
| `GET /api/sections/{section}` | The text of one section. It is the same for everyone and needs no sign-in, so browsers may keep it. The answer to its question isn't in it | 2 |
| `GET`, `PATCH /api/margins/{section}` | Their own margin of a section: the latest entry that fits it, with the day it is on, and what they wrote there. It is empty for whoever isn't signed in, and leaves out the same things as `GET /api/badges`. The question to think about is the same for everyone, so it comes with the section. `PATCH` saves the note, once the badge is coloured in | 2 |
| `GET /api/animations/{section}` | What a badge says while it acts out its lesson. The same for everyone | 2 |
| `GET /api/challenges` | How far they are with the challenge of each chapter: the question that is up, and which of the ones before were right. Also which stamps they earned, and how they pressed them. Like the next three, only for someone who is signed in | 2 |
| `POST /api/challenges/{chapter}` | Starts a challenge with five questions, in place of the one before | 2 |
| `POST /api/challenges/{chapter}/answers` | Answers the question that is up. It says whether that was right, what the right one is and which section explains it. Only the first answer to a question counts | 2 |
| `PATCH /api/challenges/{chapter}` | Saves how the big stamp was pressed. Pressing it again uses this too. Before it is earned, `404` | 2 |
| `POST /api/telegram` | Makes a link that connects Telegram. It takes the two ticks of someone who hasn't written anything yet, and without them it answers `403`. When a chat is connected already, there is no link in the answer | 4 |
| `DELETE /api/telegram` | Disconnects it | 4 |
| `POST /telegram/webhook` | Receives messages and pressed buttons from Telegram, and answers with the first thing the bot does. `403` without [our secret](telegram.md) | 4 |
| `POST /emails/stop/{key}` | Stops [the email on Mondays](../product/week.md#the-email-on-mondays) for whoever got this key in one. The page at the same address asks for it, and so do [mail programs](https://www.rfc-editor.org/rfc/rfc8058). So it needs no cookie, and doesn't have to come from a page of ours. `404` when the key is nobody's | 7 |
| `GET /api/weeks/{date}` | The week with this day: what they wrote, the badges they coloured in, [what code says about it](../product/week.md#what-code-says-about-a-week), and which other weeks there are. `latest` is the last week that is over and has an entry. Only for someone who is signed in | 5 |
| `POST /api/weeks/{date}` | They read this week to its end. The first time, that brings a hidden badge. `404` when code had nothing to say about it | 5 |
| `POST /api/weeks/{date}/headline` | They asked [the headline](../product/week.md#one-made-up-headline) of this week its question. The first time, that brings a hidden badge. `404` when this week has none | 6 |
| `PATCH /api/weeks/{date}` | Keeps [the question of last week](../product/week.md#the-question-in-today) in Today, or takes it out. After Sunday it goes by itself. `404` for any other week, or when it has no question | 5 |

## Rules

- **A question never comes with its answer.** The server decides whether a choice is right.
- **An error never carries what someone wrote.** The generated code puts the whole request into its errors. `QuietErrors` in `server/Sources/API/` answers with the status alone, and only the kind of error goes into the log.
- **An answer that is only for one browser says `no-store`,** so nobody finds a diary in the cache of a shared computer. `ReadCookies` puts it on everything but the chapters, foods, sections and animations of the book, so a new address has it by itself.
- **A body has a limit,** 2 MB for now. The generated code has none, so `BodyLimit` reads the body before it.
- **The generated code doesn't know who is asking.** A middleware finds out and hands it on with a `TaskLocal`. The [README of swift-openapi-hummingbird](https://github.com/hummingbird-project/swift-openapi-hummingbird) shows how.
- **Every query names its person,** and someone else's id answers `404`. One test signs in as B and tries every address on everything A has. A new address gets a line there.
- **A `POST`, `PATCH` or `DELETE` that doesn't come from our own address is refused.** The browser says so itself, in `Sec-Fetch-Site`, and an older one in `Origin`. `OwnPagesOnly` reads them. Only Telegram and mail programs come another way, each with a secret in its place. With `curl`, add the header `Origin: http://localhost:8080`.
- **A cookie goes past the generated code,** because that code changes the spaces and semicolons a cookie needs. `ReadCookies` reads and sends them.
- The page for printing is part of the front end, and uses the addresses above.

## Who is this?

`GET /api/session` answers `stranger`, `guest`, `taken`, `trial` or `member`, and what that page needs: the name tag for a guest and for someone signed in, how many entries are left, the date they are kept until, whether the ticks are done, whether signing in is open, and whether the whole site is. [Once it is](sign-in.md#once-the-site-is-open-to-everyone), nobody is a `stranger` or finds a seat `taken`.

## When an entry is refused

`POST /api/entries` takes the entry's `id`, which the browser makes, so sending it again gives the same answer and saves nothing new. The first entry carries the two ticks, and once the site is open to everyone, where they live. When it refuses, it answers with a short code that the page turns into words:

| Code | When |
| --- | --- |
| `403 no_invite` | This browser has no invite and no account. Once the site is open to everyone, this doesn't come up any more |
| `403 seat_taken` | The invite connected to an account, and this browser isn't signed in to it. Once the site is open to everyone, only when another tab signed in with this trial at the same moment |
| `403 ticks_missing` | The two ticks aren't done, or the answer where they live is missing |
| `409 trial_full` | Three entries are written |
| `409 full_today` | Too many new trials today, from this IP address or on the whole site. Only once the site is open to everyone |
| `422 too_long` | More than 500 characters, counted the way the browser counts them |

An entry without words, or with an `id` that is taken by someone else or by other words, gets a bare `400`. The page never sends one.
