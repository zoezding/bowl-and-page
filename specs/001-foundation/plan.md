# 001 Foundation: plan

Spec: [spec.md](spec.md)

## Approach

Someone on trial and someone with an account are the same thing: one row in `users`. The row appears at the two ticks, with a date to expire. Signing in with Google fills in the account and removes the date, so the entries never move.

What we turned down:

- **A separate table for trials.** Signing in would mean copying entries, and a copy can fail halfway.
- **swift-jobs, for now.** The only background work here is deleting what has expired. One `DELETE` every hour does that, and running it twice does no harm. swift-jobs joins when a job must run exactly once.

## Parts

```
browser ── the page ──────────────── web/
   │
   ├── /invite, /auth ── plain pages and redirects
   ├── /api ──────────── typed by openapi.yaml
   └── everything else ─ the built page, or index.html
   │
server ── PostgreSQL
   ├───── Google (sign-in)
   └───── Telegram (messages to Zoe only)
```

Two files in `content/` start with this feature, and both sides read them:

| File | What it holds |
| --- | --- |
| `emergency.json` | The one reply, the phrases that bring it up, and example sentences that should and shouldn't match |
| `table.json` | The 16 foods on the table: `id`, name and picture. The small fact of each comes from `food-facts/food-facts.json` |

The two text pages live in `content/pages/` as plain HTML, so we need no library to show them.

## New libraries

Task 0.3 builds the Swift ones together before we start.

| Library | Why we need it |
| --- | --- |
| postgres-migrations | Changes the tables when the server starts, and remembers what it did |
| swift-openapi-generator, with its runtime and Hummingbird parts | Swift types and routes from `openapi.yaml` |
| jwt-kit | Checks that a sign-in really comes from Google |
| async-http-client | Calls Google and Telegram. `000-first-checks` adds it first, to call Claude |
| React Router, TanStack Query | Pages with their own address, and keeping what they show up to date |
| `@fontsource-variable/literata` | Our own copy of the font, so Google doesn't learn who visits |
| Playwright, for tests only | Walks the whole path in a real browser |

## API

`/api` is described in `openapi.yaml`, and Swift and TypeScript types come from it. `/invite` and `/auth` answer with pages and redirects, so they are ordinary routes.

| Address | What it does | Rules |
| --- | --- | --- |
| `GET /invite/{code}` | Sends the page with the chat preview in its HTML, and remembers the invite in this browser | R1, R2, R5 |
| `GET /auth/google` | Starts signing in, and remembers which page to come back to | R20 |
| `GET /auth/google/callback` | Checks the answer, then makes, finds or joins the account | R3, R21 |
| `POST /auth/logout` | Ends this browser's session | R22 |
| `GET /api/session` | Who is this? `stranger`, `guest`, `taken`, `trial` or `member`, and what that page needs: the name tag, entries left, the date they are kept until, whether the ticks are done | R2, R3, R6, R8, R9 |
| `POST /api/entries` | Saves one entry. The first one carries the two ticks | R6, R8, R11, R13, R14, R19 |
| `GET /api/days` | The open day and the three latest before it, with their entries | R16, R17 |
| `GET`, `PATCH /api/settings` | Email, time zone, and how many entries there are | R16, R25 |
| `GET /api/export` | Everything about this person, as one JSON file | R24 |
| `DELETE /api/account` | Deletes everything about this person | R25 |

`POST /api/entries` takes the entry's `id`, which the browser makes, so sending it again gives the same answer and saves nothing new. It refuses, with a short code the page turns into words, when:

| Code | When |
| --- | --- |
| `403 no_invite` | This browser has no invite and no account |
| `403 seat_taken` | The invite connected to an account, and this browser isn't signed in to it |
| `403 ticks_missing` | The two ticks aren't done |
| `409 trial_full` | Three entries are written |
| `422 too_long` | More than 500 characters, counted the way the browser counts them |

Any `POST`, `PATCH` or `DELETE` that doesn't come from our own address is refused. Someone else's `id` answers `404`.

## Data

Four tables. An `invites` row stands for a link, `users` for a person, `sessions` for a browser, `entries` for what they wrote.

| Table | Columns |
| --- | --- |
| `invites` | `id`, `code_hash` (unique), `name`, `line`, `foods`, `created_at` |
| `users` | `id`, `invite_id`, `google_id` (unique), `email`, `time_zone`, `adult_at`, `ai_consent_at`, `created_at`, `expires_at` |
| `sessions` | `token_hash`, `user_id`, `expires_at` |
| `entries` | `id`, `user_id`, `words`, `written_at`, `time_zone`, `day` |

What the database itself makes sure of:

- A user has a Google account or a date to expire, never both and never neither.
- At most one user with a Google account points at an invite. That is R1.
- `words` is at most 500 characters.
- Deleting a user deletes their sessions and entries.

What goes when:

- **An account is deleted.** The user, their sessions and entries, and their invite, in one transaction.
- **A trial runs out.** The user, their sessions and entries. The invite stays, so the link starts over.

A trial entry locks its invite while it is saved, so two at once can't make four. `day` is worked out from `written_at` and `time_zone`, and passed to PostgreSQL as text.

## Signing in

- Google's standard OpenID Connect, with `state`, `nonce` and PKCE. The server checks the signature, who the answer is for, and that it is still valid. It keeps the account ID and email, and drops Google's tokens.
- The three secrets of one sign-in sit in a cookie for ten minutes. The page to come back to is chosen from a fixed list, never taken from the address.
- A session is 32 random bytes in a cookie that page code can't read: `HttpOnly`, `Secure`, `SameSite=Lax`. The database keeps only its hash. The invite cookie works the same way.
- Google may take ten seconds. After that we show the "Google isn't answering" page.
- Google's own list of test users doesn't keep strangers out, so our invite check does.

## Keeping words private

- Hummingbird's request log writes the whole address, which would put invite codes and Google's one-time codes in our logs. We replace it with our own: method, route such as `/invite/{code}`, status, time taken, and a request number.
- An alert to Zoe holds the kind of error, the route and the request number. The same error is sent at most once an hour.
- `Referrer-Policy: same-origin` keeps invite links from reaching other sites. A content security policy lets the page load from our own address only.
- "Ming sat down." goes out after the first entry is saved. If Telegram fails, the entry is still saved.

## Risks

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| Some chat apps hide that they are one | Zoe opens a link in each app her friends use, in 0.18 | Add that app's sign to the list. If Google refuses, the page still says to use Safari or Chrome |
| The generated Swift code doesn't fit Hummingbird, or builds too slowly | 0.4 tries it with one address, before anything depends on it | Keep `openapi.yaml` and the TypeScript types, and write the Swift routes by hand |
| The real Google behaves unlike our stand-in | 0.11 ends with a real sign-in on your own computer | Fix the stand-in to match, then the code |
| The emergency list misses something, or goes off by mistake | Both test suites read the examples in `emergency.json`. Zoe reads the list in 0.10 | Change the list. No code changes |
| Old and new server run side by side during a deploy | Every table change only adds. The next release removes | Go back to the version before |
| 512 MB of memory is too little | We look at the graph after 0.7 and again after 0.18 | Move to 1 GB, about US$5 more a month |
| The database allows 22 connections | Each server takes at most 8 | Lower it to 5 |

## Tests

| What | How | When |
| --- | --- | --- |
| R1 to R4, R6, R8, R11, R13, R14, R16, R19 to R26 | Swift tests against a real PostgreSQL. A stand-in for Google signs its own answers, so our checks really run | Every pull request |
| R23 | One test signs in as B and tries every address on everything A has. A new address without a line there fails the test | Every pull request |
| R18 | The examples in `emergency.json`, read by the Swift tests and by Node's own test runner | Every pull request |
| R26 | A test writes an odd sentence, makes errors happen, and looks for the sentence and the invite code in the logs and alerts | Every pull request |
| R9, R10, R12, R15, R17, and the whole path | Playwright, at phone and computer size, from invite to deleted account | Every pull request, from 0.14 on |
| R5, R27, R28, and every row of "When things go wrong" | By hand, on a real phone and a computer, written down in the last pull request | 0.18 |
| R7 | Nothing in this feature knows an AI provider's address | By reading |

## Constitution check

- **4, safety first.** The word list is English only and covers only emergencies. That is why no friend gets an invite before `002-log-a-meal`.
- **6, health data.** The name on an invite goes to Telegram. The privacy policy says so.
- **10, stay small.** The table above gives a reason for each library. swift-jobs, which our notes had planned here, waits.
