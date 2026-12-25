# 001 Foundation: tasks

Plan: [plan.md](plan.md)

Do them in order unless a task says otherwise. One pull request each. `main` always works, and from 0.7 on it is live.

The numbers match the comments in the code. 0.1, the test sentences for AI, moves to `002-log-a-meal`, and 0.2, the badge rule experiment, moves to `003-badges`. Both can be tried any time.

## Accounts only Zoe can open

None of these can be done from the repo. Passwords and keys never go into it.

- [ ] **DigitalOcean**, with the smallest managed PostgreSQL in Toronto. Needed for 0.7.
- [ ] **bowlandpage.com**, managed at Cloudflare, with an address privacy@bowlandpage.com that reaches her. Needed for 0.7.
- [ ] **Google Cloud**, a project for signing in, with two return addresses: one on bowlandpage.com, one on localhost. Needed for 0.11.
- [ ] **Telegram**, a test bot from @BotFather that only she talks to. Needed for 0.16.

## An empty site, live

- [x] **0.3 A repo that runs on your computer**
  - Done in pull request 1.

- [ ] **0.4 One description of the API**
  - Write the `/api` addresses of the plan in `openapi.yaml`.
  - Generate the Swift types and routes from it, as TypeScript already does. Start with `GET /api/session`, which answers `stranger` for now.
  - Done when: changing one field name in the YAML stops both sides from compiling.

- [ ] **0.5 The page's frame** (R5, R27)
  - Add React Router and TanStack Query, with empty pages for Home, Sign in, Today, Settings and the two text pages.
  - Serve Literata ourselves, and use the colours in `design/palette.css`.
  - The server sends the built page, answers unknown addresses with `index.html`, and unknown `/api` addresses with `404`. It adds the security headers.
  - Done when: `localhost:8080` shows Home, and reloading `/settings` still works.

- [ ] **0.6 Checks before merging**
  - Here already: the image builds, and three checks run on every pull request.
  - Add PostgreSQL to the server check, so tests can use a real one.
  - Commit `server/Package.resolved`, so every build uses the same library versions.
  - Zoe turns on protection for `main`: the three checks must pass before merging.
  - Done when: a pull request with a failing test can't be merged.

- [ ] **0.7 The live site**
  - Write the settings of the site in `.do/app.yaml`: Toronto, 512 MB, one server, checked at `/health`. Keys are typed into DigitalOcean, encrypted.
  - Connect to the managed database over TLS with its own certificate, with at most 8 connections. Only this app may reach it.
  - Point bowlandpage.com at the site. Cloudflare only does DNS.
  - When the server stops, it finishes the requests it has first.
  - Done when: merging to `main` changes https://bowlandpage.com without anyone doing anything else.

## Data, invites and signing in

- [ ] **0.8 Four tables** (R1, R8, R16, R23)
  - Create `invites`, `users`, `sessions` and `entries` when the server starts, with the promises listed in the plan. Only one server at a time may do this.
  - Done when: starting twice, or two servers at once, gives the same tables and no error. An entry written at 23:30 in Toronto counts for that day.

- [ ] **0.9 Invite links** (R1, R2, R3, R4, R5, R26)
  - A command makes a link: `invite "Ming" --line "You always get the noodles." --foods noodles,eggs,coffee,greens`. The line and the foods can be left out.
  - `GET /invite/{code}` sends the preview title and picture, asks search engines to stay away, and remembers the invite. A connected or unknown link gives no name away.
  - Replace the request log with our own, which never writes a whole address.
  - Done when: a link posted in a chat shows "Ming, Zoe saved you a seat" and is still unused. The invite code is nowhere in the log.

- [ ] **0.10 Trial entries** (R6, R7, R8, R9, R11, R13, R14, R15, R16, R18, R19)
  - `POST /api/entries` and `GET /api/days`, with the plainest page that works.
  - The two ticks make the person. Nothing is sent before them.
  - Write `content/emergency.json`, and check it in the browser and on the server. Zoe reads the list.
  - Notice a chat app's own browser, and ask for Safari or Chrome before the first entry.
  - Done when: pressing twice saves one entry, and a fourth is refused. "Ate peanuts, can't breathe" shows the message with the network turned off, and "Breathing exercises after lunch" doesn't.

- [ ] **0.11 Signing in with Google** (R3, R20, R21, R22, R26)
  - Sign in, cancel, and sign out, as the plan describes. A middleware tells every `/api` route who is asking.
  - Tests use a stand-in for Google.
  - Done when: three trial entries are still there after signing in. A Google account without an invite, or a second one on the same invite, can't get in. Cancelling brings back the words in the box. A real Google account works on localhost.

- [ ] **0.12 Joining a diary that exists** (R21)
  - If the Google account has a diary, move the trial's entries into it and remove the trial, in one transaction.
  - Done when: old and new entries are all there, each one once, even if signing in is tried twice at the same moment.

- [ ] **0.13 Nobody sees anyone else's things** (R23)
  - Done when: a test signed in as B tries every address on everything A has, and gets nothing. Adding an address without adding it to this test fails.

## The pages

These follow the pictures in the spec, on the web and on a phone. Each one adds its steps to the Playwright walk.

- [ ] **0.14a Home and the invite** (R2, R6, R10, R12, R13, R18, R28)
  - The table with its 16 foods and `content/table.json`. The name tag, "Sit down", the slip with two ticks, the emergency message, a taken seat, and the chat app notice.
  - Without an invite: tap a food, read its fact.
  - The pictures of the foods and the preview come from the design canvas.
  - Done when: every Home and Invite picture in the spec has a matching page, and each food works from the keyboard.

- [ ] **0.14b The diary page** (R9, R10, R13, R15, R17, R27, R28)
  - Today, the trial's page, the name tag on page one, the ticks for someone who signed in without a trial, and three closed days beside the open one.
  - Done when: entries written on Monday are found and opened on Wednesday, right after signing in.

- [ ] **0.14c Sign in, Settings and the two text pages** (R16, R20, R22, R27, R28)
  - Sign in with its four states. Settings with the account, time zone, download, sign out and delete.
  - Privacy policy and Your health data in `content/pages/`, true for what the site does now. Zoe reads both.
  - Done when: someone can go from an invite link to Today on a phone, change the time zone, and sign out.

## Before anyone else's words

- [ ] **0.15 Download, delete and clean up** (R8, R24, R25)
  - `GET /api/export`, `DELETE /api/account` with its question, and an hourly clean-up of what has expired.
  - Done when: after deleting an account, none of the four tables knows that person. A trial set to end yesterday is gone after the clean-up, and its link works again.

- [ ] **0.16 Messages to Zoe** (R26)
  - Errors, and "Ming sat down.", through the test bot. A free outside service opens `/health` every five minutes and tells her when it fails.
  - Done when: a made-up error reaches her phone once, without a word of any entry. Stopping the server reaches her too. With Telegram out of reach, entries are still saved.

- [ ] **0.17 Practise a restore** (R25)
  - Write an entry, delete it, and bring back the database from just before. Then remove the extra database, which costs money while it exists.
  - Done when: the entry was seen again, and the README has the steps and how long they took, without any database address.

- [ ] **0.18 Walk through the spec** (all)
  - Try every line of "Done when" and every row of "When things go wrong", on a real phone and a computer, and a link in each chat app Zoe's friends use.
  - Done when: each is ticked in the spec, with a note on how it was checked.
