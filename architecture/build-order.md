# Build order

What we build, one small piece after another. What people can do is in [`product/`](../product/overview.md), how it's built is on these pages, and this one says what comes next.

- **One task is one pull request,** on its own branch, such as `0.4-api`. Do them in order unless a task says otherwise.
- **Its description is the spec,** half a page long: what it does, what isn't in it, when it's done, and what we turned down. For anything bigger than a small fix, it comes first, as a draft, and the code follows once Zoe says yes.
- **Tick a task in the pull request that finishes it.** It's finished when its "Done when" holds: a test shows it, or a note in the pull request says how it was checked by hand.
- **`main` always works,** and once the site is live, every merge changes it.
- **What holds after the merge goes on the page it belongs to,** in the same pull request. If it's about what people can do, ask Zoe first.

## The steps at a glance

Steps 0 to 6 are v0. Step 7 is v1, open to everyone.

| Step | What it adds | Read first | Pictures |
| --- | --- | --- | --- |
| Before 0 | Trying the parts we are least sure of | [AI](ai.md), [Badge engine](badge-engine.md) | |
| 0 | Invites, a trial of three entries, signing in, and keeping, exporting and deleting a diary | [Home and signing in](../product/home-and-sign-in.md), [Privacy and safety](../product/privacy-and-safety.md), [Signing in](sign-in.md), [Data](data.md), [API](api.md), [Deployment](deployment.md) | [Home](../design/screens/README.md#home), [Invites](../design/screens/README.md#invites), [Sign in](../design/screens/README.md#sign-in), [Settings](../design/screens/README.md#settings) |
| 1 | Turning a sentence into foods, feelings and claims, and answering the unexpected | [Entries](../product/entries.md), [Safety messages](../product/safety-messages.md), [The path of an entry](entry-flow.md), [AI](ai.md), [Jobs](jobs.md) | [Today](../design/screens/README.md#today) |
| A small slice | Nine badges from sentence to colour, for two or three friends | [Badges](../product/badges.md), [Badge rules](../product/badge-rules.md) | [Today](../design/screens/README.md#today) |
| 2 | The whole Food Almanac, open to everyone, with the food badges and the chapter challenges | [Badges](../product/badges.md), [Food Almanac](../product/food-almanac.md), [Badge engine](badge-engine.md), [Content files](content-files.md), [Movement](movement.md), [Front end](front-end.md) | [Food Almanac](../design/screens/README.md#food-almanac), [Chapter challenge](../design/screens/README.md#chapter-challenge) |
| 3 | What moves in the last four chapters | [Movement](movement.md) | |
| 4 | Telegram | [Telegram bot](../product/telegram.md), [Telegram](telegram.md), [Jobs](jobs.md) | [Settings](../design/screens/README.md#settings) |
| 5 | The weekly summary and the hidden badges | [The weekly summary](../product/week.md), [Hidden badges](../product/badges.md#the-17-hidden-badges), [AI](ai.md#the-weekly-summary), [Jobs](jobs.md) | [Week](../design/screens/README.md#week) |
| 6 | The newspaper in Level 5 | [Content files](content-files.md), [The weekly summary](../product/week.md) | |
| 7 | Everything v1 needs before anyone can sign up | [Before v1](../product/before-v1.md), [Decisions](decisions.md#not-in-v0), [Limits and costs](limits-and-costs.md) | |

For every page, also read the [design handoff](../design/handoff.md).

Two or three friends try the small slice. After step 2 a few more are invited, and from then on each finished step goes live. The design comes before each step, and is settled when Zoe has seen it on a phone and says yes.

## Before step 0

These don't need each other, but the home page goes before the first badge, because both start the page.

- [ ] **0.1 Can Claude read an entry?** 50 made-up entries with the right answers, and `reading-test`, the command that sends them to Claude and [writes a report](ai.md#choosing-the-model).
  - Done when: the report is in the repo. It says how many entries were right, how many foods were unknown, how long an answer took, and which model we start with.
- [x] **0.2 Can Swift run a badge rule?** The [first nine](../product/badge-rules.md#first-nine-that-surprise) of the badge list in Rego, with their test cases in one file, and the Swift code that asks it.
  - Done when: three bowls of beef noodle soup bring Iron, Water and The route in `opa test` and in `swift test`.
- [ ] **0.3 Run the server on Zoe's computer.** The code is there.
  - Done when: a fresh clone runs on her Mac by following the README, and `/health` answers `200`.
- [ ] **The home page, online.** The real server sends the one page that is ready for strangers: the table of food, as someone without an invite sees it. Pick a food, read its small fact. Nothing to write, nothing saved, no database. It does part of 0.5 and 0.7.
  - Done when: merging to `main` changes https://bowlandpage.com by itself, and Zoe has tried the page on a real phone.
- [ ] **The first badge, on one page.** Write a meal, see which badge it brings, colour it in. No account, no AI, nothing saved. It has an address of its own that the live site doesn't have. Only Zoe uses it, on her own computer, because it can't recognise [signs of a hard time](../product/privacy-and-safety.md#safety).
  - Done when: she has tried it on a real phone and says whether it is as much fun as it looks.

## Step 0, the foundation

A friend opens an invite, writes three entries, signs in with Google and finds them on Today. Entries are only saved as words: finding foods and badges comes later.

**Until step 1 can answer worrying entries, only Zoe gets an invite.** The word list for emergencies is English only, and doesn't know the other cases.

### Accounts only Zoe can open

What each one is for is in [Deployment](deployment.md#accounts-zoe-has-to-open).

- [ ] DigitalOcean. Needed for 0.7
- [ ] Cloudflare, with an address privacy@bowlandpage.com that reaches her. Needed for 0.7
- [ ] Google Cloud. Needed for 0.11
- [ ] Telegram, a test bot. Needed for 0.16

### An empty site, live

- [ ] **0.4 One description of the API.** Write the `/api` addresses of step 0 in `openapi.yaml`, and generate the Swift types and routes from it, as TypeScript already does. Start with `GET /api/session`, which answers `stranger` for now.
  - Done when: changing one field name in the YAML stops both sides from compiling.
- [ ] **0.5 The page's frame.** React Router and TanStack Query, with empty pages for Home, Sign in, Today, Settings and the two privacy pages. Our own copy of the font, and the colours in `design/palette.css`. The server sends the built page, answers unknown addresses with `index.html` and unknown `/api` addresses with `404`, and adds the [security headers](deployment.md#what-the-browser-may-do).
  - Done when: `localhost:8080` shows Home, and reloading `/settings` still works.
- [ ] **0.6 Checks before merging.** The image builds and three checks run already. Add PostgreSQL to the server check, so tests can use a real one. Zoe turns on protection for `main`.
  - Done when: a pull request with a failing test can't be merged.
- [ ] **0.7 The live site.** The [settings](deployment.md#going-live) in `.do/app.yaml`, the managed database over TLS with its own certificate, and bowlandpage.com. The home page for people without an invite can go online before the database is there.
  - Done when: merging to `main` changes https://bowlandpage.com without anyone doing anything else.

### Data, invites and signing in

- [ ] **0.8 Four tables.** [`invites`, `users`, `sessions` and `entries`](data.md#the-first-four-tables), made when the server starts. Only one server at a time may do this. From here on, the server doesn't start without a database.
  - Done when: starting twice, or two servers at once, gives the same tables and no error. An entry written at 23:30 in Toronto counts for that day.
- [ ] **0.9 Invite links.** The command that makes one, the address that opens it, and [our own request log](deployment.md#hearing-about-errors).
  - Done when: a link posted in a chat shows "Ming, Zoe saved you a seat" and is still unused. The invite code is nowhere in the log.
- [ ] **0.10 Trial entries.** `POST /api/entries` and `GET /api/days`, with the plainest page that works. The two ticks make the person, and nothing is sent before them. Write `content/emergency.json` and check it in the browser and on the server. Zoe reads the list. Notice a chat app's own browser.
  - Done when: pressing twice saves one entry, and a fourth is refused. "Ate peanuts, can't breathe" shows the message with the network turned off, and "Breathing exercises after lunch" doesn't.
- [ ] **0.11 Signing in with Google.** Sign in, cancel and sign out. A middleware tells every `/api` route who is asking.
  - Done when: three trial entries are still there after signing in. A Google account without an invite, or a second one on the same invite, can't get in. Cancelling brings back the words in the box. A real Google account works on localhost.
- [ ] **0.12 Joining a diary that exists.** Move the trial's entries into it and remove the trial, in one transaction.
  - Done when: old and new entries are all there, each one once, even if signing in is tried twice at the same moment.
- [ ] **0.13 Nobody sees anyone else's things.**
  - Done when: a test signed in as B tries every address on everything A has, and gets nothing. Adding an address without adding it to this test fails.

### The pages

They follow the pictures, on the web and on a phone. The pictures show the finished site, so leave out what belongs to a later step and put nothing in its place: badges, questions, highlighted words, "Undo" and "Edit", anything about Telegram, and links to the Food Almanac and Week. "Keep your 3 entries and 5 badges" becomes "Keep your 3 entries". Movement and light wait for step 2, and so does putting foods on the plate by hand. Until then the box says "What did you eat?".

- [ ] **0.14a Home and the invite.** The table with its 16 foods and `content/table.json`, the name tag, "Sit down", the slip with two ticks, the emergency message, a taken seat, and the chat app notice. Without an invite: tap a food, read its fact. The foods are in `design/canvas/pictures/`, and the preview is `design/screens/invite/link-preview.webp`.
  - Done when: every Home and Invites picture has a matching page, and each food works from the keyboard.
- [ ] **0.14b The diary page.** Today, the trial's page, the name tag on page one, the ticks for someone who signed in without a trial, and the three closed days.
  - Done when: entries written on Monday are found and opened on Wednesday, right after signing in.
- [ ] **0.14c Sign in, Settings and the two privacy pages.** Sign in with its four states. Settings with the account, time zone, download, sign out and delete. The two pages say what the site does now, not what we plan. Zoe reads both.
  - Done when: someone can go from an invite link to Today on a phone, change the time zone, and sign out.

### Before anyone else's words

- [ ] **0.15 Download, delete and clean up.**
  - Done when: after deleting an account, none of the four tables knows that person. A trial set to end yesterday is gone after the clean-up, and its link works again.
- [ ] **0.16 Messages to Zoe.** Errors, and "Ming sat down.", through the test bot. A free outside service watches `/health`.
  - Done when: a made-up error reaches her phone once, without a word of any entry. Stopping the server reaches her too. With Telegram out of reach, entries are still saved.
- [ ] **0.17 Practise a restore.** Follow [Backups](deployment.md#backups-and-deleting).
  - Done when: the deleted entry was seen again, and the README has the steps and how long they took, without any database address.
- [ ] **0.18 Walk through it.** Every row of [When something goes wrong](../product/home-and-sign-in.md#when-something-goes-wrong), on a real phone and a computer, and a link in each chat app Zoe's friends use. The row about barely eating waits for step 1, and what someone without an invite sees in the Food Almanac for step 2.
  - Done when: a note in the pull request says how each one was checked.

### What could go wrong

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| Some chat apps hide that they are one | Zoe opens a link in each app her friends use, in 0.18 | Add that app's sign to the list. If Google refuses, the page still says to use Safari or Chrome |
| The generated Swift code doesn't fit Hummingbird, or builds too slowly | 0.4 tries it with one address, before anything depends on it | Keep `openapi.yaml` and the TypeScript types, and write the Swift routes by hand |
| The real Google behaves unlike our stand-in | 0.11 ends with a real sign-in | Fix the stand-in to match, then the code |
| The emergency list misses something, or goes off by mistake | Both test suites read the examples in `emergency.json`. Zoe reads the list in 0.10 | Change the list. No code changes |
| Old and new server run side by side during a deploy | Every table change only adds. The next release removes | Go back to the version before |
| 512 MB of memory is too little | Look at the graph after 0.7 and again after 0.18 | Move to 1 GB, about US$5 more a month |
| The database allows 22 connections | Each server takes at most 8 | Lower it to 5 |

## The other steps

A step gets its list of small tasks here when we start it.

- **Step 1, logging.** One sentence becomes a meal, a feeling or a claim. *Done when* most of 50 real sentences need no correction, and two sentences for each case under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected) give what the table says.
- **Between steps 1 and 2, one small slice from start to end.** Only the [first nine](../product/badge-rules.md#first-nine-that-surprise) sections with one question each, all the way from writing a sentence to colouring a badge in. No chapter challenge and no complex movement yet. Emergencies, Safety and the privacy notice come before any friend gets a link. *Done when* two or three friends have each written three entries, and answered a question that one of them brought.
- **Step 2, the whole Food Almanac and the food badges.** All 47 sections, open to everyone, each with its three steps and its question. The cover, the six chapters with their opening texts and challenges, and Foods, A to Z at the back. The [whole list](../product/badge-rules.md#the-list) that says which badge an entry brings, the line in the margin, the small facts of the 36 food badges, and the replies for when there is no new badge. The badge animations and the opening pictures of the first two chapters. *Done when* someone without an account can read all 47 pages and answer every question, the same beef noodle soup brings a different knowledge badge 21 times, and Zoe has stamped the first two chapters herself. Then finish the v0 parts of [Privacy and safety](../product/privacy-and-safety.md) before sending invites. Ask a few friends to write two or three meals and read the pages they bring, and to read one more page that no meal brought. A few days later, ask which one they remember.
- **Step 3, what moves in the last four chapters.** The other 32 badge animations, and the opening pictures of chapters 3 to 6. Until then, a right answer there colours the badge in and stamps it, and that's all. *Done when* every one of the 47 badges acts out its lesson on a real phone.
- **Step 4, Telegram.** The bot, the suggestion in Today and the small page in Settings. *Done when* a friend who got no explanation connects it by following the instructions.
- **Step 5, the weekly summary and the hidden badges.** *Done when* Zoe has logged for a week, and every sentence in the summary matches an entry.
- **Step 6, the newspaper in Level 5.** The opening where words drop out of a headline, the bowl on the last page of the book, and the made-up headline in the weekly summary. Only then can the hidden badge Headline hunter be found. *Done when* there are 12 headlines, reviewed, and Zoe has seen through one in her own summary.
- **Step 7, going public.** This is v1. Finish [Before v1](../product/before-v1.md), then open it to everyone.
