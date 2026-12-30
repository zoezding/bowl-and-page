# Build order

**Stopped on 29 December 2026.** Zoe doesn't go on with the diary. The live site is the book, [without a server](deployment.md#without-a-server). The open tasks below stay as they were, in case someone goes on.

What we build, one small piece after another. What people can do is in [`product/`](../product/overview.md), how it's built is on these pages, and this one says what comes next.

- **One task is one pull request,** on its own branch, such as `0.4-api`. Do them in [this order](#the-order) unless a task says otherwise.
- **Its description is the spec,** half a page long: what it does, what isn't in it, when it's done, and what we turned down. For anything bigger than a small fix, it comes first, as a draft, and the code follows once Zoe says yes.
- **Tick a task in the pull request that finishes it.** It's finished when its "Done when" holds: a test shows it, or a note in the pull request says how it was checked by hand.
- **`main` always works,** and once the site is live, every merge changes it.
- **What holds after the merge goes on the page it belongs to,** in the same pull request. If it's about what people can do, ask Zoe first.

## The order

The numbers are names, not the order. There are two lines, the book and the diary, and until 2.9 neither needs the other. So the book doesn't wait for accounts, and both can move at once. Two tasks of one line can be open together if they don't touch the same code.

| | Tasks | What there is afterwards |
| --- | --- | --- |
| The book | [2.1 to 2.8](#the-book-on-its-own) | Anyone can read all 47 sections and colour in their badges |
| The diary | [Step 0](#step-0-the-foundation), up to 0.17 | An invite, and entries that are still there tomorrow. Only Zoe has one |
| | [Step 1](#step-1-logging) | It understands a sentence, and knows what to say when one sounds serious |
| | [The small slice](#the-small-slice) | Two or three friends write, and colour in a badge that their meal brought |
| | [Signing in](#signing-in-right-after-the-small-slice) | Friends keep their diary for good. It has to follow within seven days, because a trial ends then |
| Both | [2.9 to 2.19](#the-book-meets-the-diary), then steps 3, 4, 5 and 6 | v0 is finished |

Changed on 26 December 2026. Before, the book waited for step 1, and signing in came before the first friend. That day the book became [the same for everyone](decisions.md#what-we-build-with), so it needs no account, no database and no AI. And two or three friends who write three entries each need no account either.

### What the first friends need

Changed on 27 December 2026: going live soon matters more than having everything. So the first friends don't wait for all of step 0 and step 1. Nothing is dropped.

**Before them, in this order:**

| Task | What it gives them |
| --- | --- |
| 1.4. Done | Claude sorts what they write |
| 0.13 and 0.15a. Done | Nobody sees anyone else's things, and seven days are seven days |
| 1.6 and 1.7. Done | An answer to the unexpected, and to something serious |
| S.2, S.3 and S.4. Done | The badge that their meal brings, a question about their own words, and colouring it in |
| 1.8 and 1.9. Done | They can delete an entry, as the privacy page says, and correct one |
| 0.14a. Done | The invite shows their name and Zoe's line, and they write their first entry right at the table |
| 0.14b. Done | What they ate stands on the page, and the last few days open in the book |
| 0.14d and 0.18b | Zoe has read the privacy pages and [the 12 headlines](../content/food-almanac/5-weigh-the-evidence.md#one-headline-a-week), and tried the whole way on a phone |

**After them, once signing in works:**

| Task | What there is until then |
| --- | --- |
| The bot of 0.16, which only Zoe can make | The log, and [one free check](https://docs.digitalocean.com/products/uptime/details/pricing/) at DigitalOcean that emails Zoe when the site is down |
| 0.17 | Backups that nobody has tried out yet |

## The steps at a glance

Steps 0 to 6 are v0. Step 7 is v1, open to everyone.

| Step | What it adds | Read first | Pictures |
| --- | --- | --- | --- |
| Before 0 | Trying the parts we are least sure of | [AI](ai.md), [Badge engine](badge-engine.md) | |
| 0 | Invites, a trial of three entries, signing in, and keeping, exporting and deleting a diary | [Home and signing in](../product/home-and-sign-in.md), [Privacy and safety](../product/privacy-and-safety.md), [Signing in](sign-in.md), [Data](data.md), [API](api.md), [Deployment](deployment.md) | [Home](../design/screens/README.md#home), [Invites](../design/screens/README.md#invites), [Sign in](../design/screens/README.md#sign-in), [Settings](../design/screens/README.md#settings) |
| 1 | Turning a sentence into foods, feelings and claims, and answering the unexpected | [Entries](../product/entries.md), [Safety messages](../product/safety-messages.md), [The path of an entry](entry-flow.md), [AI](ai.md), [Jobs](jobs.md) | [Today](../design/screens/README.md#today) |
| The small slice | Nine badges from sentence to colour, for two or three friends | [Badges](../product/badges.md), [Badge rules](../product/badge-rules.md), [Badge engine](badge-engine.md) | [Today](../design/screens/README.md#today) |
| 2 | The whole Food Almanac, open to everyone, with the food badges and the chapter challenges | [Badges](../product/badges.md), [Food Almanac](../product/food-almanac.md), [Badge engine](badge-engine.md), [Content files](content-files.md), [Movement](movement.md), [Front end](front-end.md) | [Food Almanac](../design/screens/README.md#food-almanac), [Chapter challenge](../design/screens/README.md#chapter-challenge) |
| 3 | What moves in the last four chapters | [Movement](movement.md), and the page of each chapter in [`food-almanac/`](../content/food-almanac/README.md) | [Food Almanac](../design/screens/README.md#food-almanac) |
| 4 | Telegram | [Telegram bot](../product/telegram.md), [Telegram](telegram.md), [Jobs](jobs.md) | [Settings](../design/screens/README.md#settings) |
| 5 | The weekly summary and the hidden badges | [The weekly summary](../product/week.md), [Hidden badges](../product/badges.md#the-17-hidden-badges), [AI](ai.md#the-weekly-summary), [Jobs](jobs.md) | [Week](../design/screens/README.md#week) |
| 6 | The newspaper in Level 5 | [Content files](content-files.md), [The weekly summary](../product/week.md) | |
| 7 | Everything v1 needs before anyone can sign up | [Before v1](../product/before-v1.md), [Decisions](decisions.md#not-in-v0), [Limits and costs](limits-and-costs.md) | [Home](../design/screens/README.md#home) |

For every page, also read the [design handoff](../design/handoff.md).

Two or three friends try the small slice. After step 2 a few more are invited. The design comes before each step, and is settled when Zoe has seen it on a phone and says yes. Where a task says "design first", its picture isn't drawn yet.

## Before step 0

These don't need each other, but the home page goes before the first badge, because both start the page.

- [x] **0.1 Can Claude read an entry?** 50 made-up entries with the right answers, and `reading-test`, the command that sends them to Claude and [writes a report](ai.md#choosing-the-model). In the first report, Haiku 5.5 wasn't good enough. 1.1 made the instructions clearer, and 1.2 decided that [we use it](ai.md#choosing-the-model).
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

Someone opens an invite, writes three entries and finds them on Today. Entries are only saved as words: finding foods and badges comes later. The last part of this step, signing in with Google, follows right after the small slice.

**Until the small slice is ready, only Zoe gets an invite.** The word list for emergencies is English only, and doesn't know the other cases. Step 1 brings those.

### Accounts only Zoe can open

What each one is for is in [Deployment](deployment.md#accounts-zoe-has-to-open).

- [x] DigitalOcean. Needed for 0.7
- [ ] Cloudflare, with an address privacy@bowlandpage.com that reaches her. Needed for 0.7
- [ ] Telegram, a test bot. Needed for 0.16
- [ ] Claude API, with its monthly cap. Needed for 1.1
- [ ] Google Cloud. Needed for 0.11

### An empty site, live

- [x] **0.4 One description of the API.** Generate the Swift types and routes from `openapi.yaml`, as TypeScript already does, for every address in it. Add `GET /api/session`, which answers `stranger` for now. Each of the other addresses comes with the task that builds it.
  - Done when: changing one field name in the YAML stops both sides from compiling.
- [x] **0.5 The page's frame.** React Router and TanStack Query, with empty pages for Home, Sign in, Today, Settings and the two privacy pages. Our own copy of the font, and the colours in `design/palette.css`. The server sends the built page, answers unknown addresses with `index.html` and unknown `/api` addresses with `404`, and adds the [security headers](deployment.md#what-the-browser-may-do).
  - Done when: `localhost:8080` shows Home, and reloading `/settings` still works.
- [x] **0.6 Checks before merging.** The image builds and three checks run already. Add PostgreSQL to the server check, so tests can use a real one. Zoe turns on protection for `main`.
  - Done when: a pull request with a failing test can't be merged.
- [x] **0.7 The live site.** The [settings](deployment.md#going-live) in `.do/app-with-the-diary.yaml`, the managed database over TLS with its own certificate, and bowlandpage.com. The home page for people without an invite went online first, before the database was there.
  - Done when: merging to `main` changes https://bowlandpage.com without anyone doing anything else.

### Data and invites

- [x] **0.8 Four tables.** [`invites`, `users`, `sessions` and `entries`](data.md#the-first-four-tables), made when the server starts. Only one server at a time may do this. From here on, the server doesn't start without a database.
  - Done when: starting twice, or two servers at once, gives the same tables and no error. An entry written at 23:30 in Toronto counts for that day.
- [ ] **0.9 Invite links.** The command that makes one, the address that opens it, and [our own request log](deployment.md#hearing-about-errors).
  - Done when: a link posted in a chat shows "Ming, Zoe saved you a seat" and is still unused. The invite code is nowhere in the log.
- [x] **0.10 Trial entries.** `POST /api/entries` and `GET /api/days`, with the plainest page that works. The two ticks make the person, and nothing is sent before them. Write `content/emergency.json` and check it in the browser and on the server. Zoe reads the list. Notice a chat app's own browser.
  - Done when: pressing twice saves one entry, and a fourth is refused. "Ate peanuts, can't breathe" shows the message with the network turned off, and "Breathing exercises after lunch" doesn't.
- [x] **0.13 Nobody sees anyone else's things.**
  - Done when: a test signed in as B tries every address on everything A has, and gets nothing. Adding an address without adding it to this test fails.

### The pages

They follow the pictures, on the web and on a phone. The pictures show the finished site, so leave out what belongs to a later step and put nothing in its place: badges, questions, highlighted words, "Undo" and "Edit", anything about Telegram, and links to the Food Almanac and Week. "Keep your 3 entries and 5 badges" becomes "Keep your 3 entries". Movement and light on Home came early, with the first look at the table. So did putting foods on the plate by hand, with 0.14a: the foods are buttons, and a friend who taps one expects it on their plate.

- [x] **0.14a Home and the invite.** The table with its 16 foods and `content/table.json`, the name tag, "Sit down", the slip with two ticks, the emergency message, a taken seat, and the chat app notice. Without an invite: tap a food, read its fact. The foods are in `design/canvas/pictures/`, and the preview is `design/screens/invite/link-preview.webp`.
  - Done when: every Home and Invites picture has a matching page, and each food works from the keyboard.
  - Two things in those pictures come with v1: a table where anyone can write, and the one for people outside Canada and the United States. The card that stays under a food came with 2.12a, because Today couldn't answer it before.
- [x] **0.14b The diary page.** Today, as someone on trial sees it, the three closed days, and the foods that stand up.
  - Done when: an entry written on Monday is found and opened on Wednesday, in the same browser, and the foods of both days stand on their pages.
- [ ] **0.14d The two privacy pages.** They say what the site does now, not what we plan. Zoe reads both.
  - Done when: Home links to both, and Zoe's list under [Before the first invite](../product/privacy-policy.md#before-the-first-invite) is done.

### Before anyone else's words

- [x] **0.15a Clean up.** The [hourly job](jobs.md) that deletes what ran out.
  - Done when: a trial set to end yesterday is gone after the clean-up, and its link works again.
- [ ] **0.16 Messages to Zoe.** Errors, and "Ming sat down.", through the test bot. A free outside service watches `/health`. The messages are there, and stay off until the server has both values of the bot. What's left are [numbers 10 and 11](deployment.md#putting-it-online), which only Zoe can do.
  - Done when: a made-up error reaches her phone once, without a word of any entry. Stopping the server reaches her too. With Telegram out of reach, entries are still saved.
- [ ] **0.17 Practise a restore.** Follow [Backups](deployment.md#backups-and-deleting).
  - Done when: the deleted entry was seen again, and the README has the steps and how long they took, without any database address.

### Signing in, right after the small slice

The seven days of the first friend are running, so nothing comes between.

- [ ] **0.11 Signing in with Google.** Sign in, cancel and sign out. A middleware tells every `/api` route who is asking.
  - Done when: three trial entries are still there after signing in. A Google account without an invite, or a second one on the same invite, can't get in. Cancelling brings back the words in the box. A real Google account works on localhost.
  - Only that last point is open. It needs Zoe's project at Google. Until then, [signing in stays closed](deployment.md#putting-it-online).
- [x] **0.12 Joining a diary that exists.** Move the trial's entries into it and remove the trial, in one transaction.
  - Done when: old and new entries are all there, each one once, even if signing in is tried twice at the same moment.
- [x] **0.14c Sign in and Settings.** Sign in with its four states. The name tag on page one, and the ticks for someone who signed in without a trial. Settings with the account, time zone, mealtimes, download, sign out and delete, what we remember from [Safety](../product/privacy-and-safety.md#safety), and the row that turns stopped badges back on. Settings has every row that works without Telegram.
  - Done when: someone can go from an invite link to Today on a phone, change the time zone, and sign out.
- [x] **0.15b Download and delete.**
  - Done when: after deleting an account, no table knows that person. A new table without a line in this test fails it.

### What could go wrong

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| Some chat apps hide that they are one | Zoe opens a link in each app her friends use, in 0.18b | Add that app's sign to the list. If Google refuses, the page still says to use Safari or Chrome |
| The generated Swift code doesn't fit Hummingbird, or builds too slowly | 0.4 tries it with one address, before anything depends on it | Keep `openapi.yaml` and the TypeScript types, and write the Swift routes by hand |
| The real Google behaves unlike our stand-in | 0.11 ends with a real sign-in | Fix the stand-in to match, then the code |
| The emergency list misses something, or goes off by mistake | Both test suites read the examples in `emergency.json`. Zoe reads the list in 0.10 | Change the list. No code changes |
| Old and new server run side by side during a deploy | Every table change only adds. The next release removes | Go back to the version before |
| 512 MB of memory is too little | Look at the graph after 0.7 and again after 0.18b | Move to 1 GB, about US$5 more a month |
| The database allows 22 connections | Each server takes at most 8 | Lower it to 5 |

## Step 1, logging

One sentence becomes a meal, a feeling or a claim, and every unexpected one gets its fixed answer. No badges yet.

*Done when* most of 50 real sentences need no correction, and two sentences for each case under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected) give what the table says. Real sentences stay out of the repo. To write more than three, Zoe raises [the limit of the trial](limits-and-costs.md#limits) on her own computer.

- [x] **1.1 The rest of the reading.** Three more fields: which kind of question it is, whether an entry is in English, and whether a claim is about losing weight, fasting or a detox. And [clearer instructions](ai.md#how-the-instructions-are-written), because Haiku took ordinary meals for something else.
  - Done when: it comes back in the right shape, and each new field has a test.
- [x] **1.2 Does it miss anything serious?** Write 60 more sentences about safety, and two for each unexpected case that Claude recognises. Run them together with the 57 we have and the 28 that [1.1 left out](https://github.com/zoezding/bowl-and-page/pull/51). A safety entry without a usable answer counts as missed. The instructions are cached, because [what is cached costs a tenth](https://platform.claude.com/docs/en/build-with-claude/prompt-caching).
  - Done when: the report is in the repo, says which model we use, and shows no missed safety case and how many false alarms. **Nobody but Zoe gets an invite before this.**
- [x] **1.3 Six more tables.** `Meal`, `MealFood`, `Feeling`, `Claim`, `HealthNote` and `Usage`, and what [`Entry`](data.md) still lacks for its queue.
  - Done when: a database that already has entries from step 0 keeps them all, and deleting a person empties the new tables too.
- [x] **1.4 Save first, sort second.** `processEntry(id)`, the loop that looks every 5 seconds, and [the retries](jobs.md). `POST /api/entries` answers `202` after 10 seconds.
  - Done when: with Claude out of reach, an entry is saved, and sorted by itself once Claude is back. Two servers at once sort it once. A restart in the middle loses nothing.
- [x] **1.5 Code checks what Claude says.** Words, their place in the sentence, times, undecided foods, and which meal a feeling belongs to, as in [How code checks it](ai.md#how-code-checks-it).
  - Done when: “Dinner at 7”, written at noon, is 7 last night. An emoji before a food doesn't shift its place. Tests cross midnight and a change of time zone.
- [x] **1.6 A fixed answer for every case.** `content/replies.json`, with the words from [Entries](../product/entries.md#when-an-entry-is-something-unexpected) and [Other fixed replies](../product/safety-messages.md#other-fixed-replies), “Save it anyway”, and “Did you eat this?”.
  - Done when: each case gives what the table says, and what the site calls “not saved” is in no table.
- [x] **1.7 When an entry sounds serious.** The seven [safety messages](../product/safety-messages.md), stopping badges and questions, and what Today shows from the next day on. The row in Settings that turns them back on comes with 0.14c, and so do the words about it for someone signed in. Claude learns to notice [not wanting to live](../product/safety-messages.md#not-wanting-to-live), so that it works in every language, and the reading test gets sentences for it.
  - Done when: each message is word for word the one in `product/`, in Today and on trial. Barely eating never leads to a question or to signing in. 911 can be tapped.
- [x] **1.8 Undo and edit.** `PATCH` and `DELETE /api/entries/{id}`, and “Add what was in it”.
  - Done when: undoing an entry takes its meals and feelings with it, editing never changes the original words, and 0.13 covers both addresses.
- [x] **1.9 Today shows what it understood.** The result with its time, one tap to undo or edit, and the eleven [pictures](../design/screens/README.md#today) from `vague` to `dizzy`.
  - Done when: each of the eleven has a matching page, on the web and on a phone.
- [x] **1.10 What it costs, and what it doesn't know.** `Usage`, the daily look at the cost, and a command that lists the undecided foods for Zoe, by word and how often.
  - Done when: with the month's money used up, entries are still saved, and sorted once there is money again. The list shows no whole entry and no name.

## The small slice

Only the [first nine](../product/badge-rules.md#first-nine-that-surprise) badges, with one question each, all the way from writing a sentence to colouring a badge in. No food badges, no chapter challenge and no badge that acts.

*Done when* two or three friends have each written three entries, and answered a question that one of them brought. They have no account yet, so signing in follows within seven days.

- [ ] **S.1 The badge rules run in the server.** The image compiles the Rego rules, the server asks them, and `TrialBadge.swift` goes.
  - Done when: the image brings Iron for beef noodle soup, and Zoe has looked at how much memory the live server uses.
- [x] **S.2 Badges and answers are saved.** `UserBadge`, `Answer` and `POST /api/answers`. Picking a badge and saving it is [one transaction](entry-flow.md#rules).
  - Done when: two entries sent at the same moment never bring the same badge, and no question comes with its answer.
- [x] **S.3 A question about their own words.** Code fills the blanks, by [these rules](../content/food-almanac/foods.md#asking-about-their-own-words). The answer is a word they tapped, or one of three buttons. Someone who left without the right one gets a spare question next time. A `HealthNote` keeps the question on the example.
  - Done when: each of the nine has a test for their own words, for three buttons, and for an entry that isn't in English. The pictures `question`, `three-choices`, `feeling` and `claim` have a matching page. *Hunger has many causes* always asks the question of the book until someone has written more.
- [x] **S.4 The moment, on Today.** What only Zoe could see at `/first-badge` before, with everything saved, for someone on trial. The badge leads to its page in the book. Don't change [the moment itself](../design/handoff.md#everywhere).
  - Done when: the pictures `trial-first`, `wrong`, `right`, `skipped` and `trial-full` have a matching page, and an invite link leads to a right answer in a real browser, on a phone and on a computer. The foods that stand up come with 0.14b. Until signing in works, `trial-full` says “Sign-ups open later.” and until which day the entries are kept.
- [x] **0.18a Walk through it on a computer.** Every row of [When something goes wrong](../product/home-and-sign-in.md#when-something-goes-wrong), with a pretend Google.
  - Done when: a note in the pull request says how each one was checked.
- [ ] **0.18b The same on a real phone,** and a link in each chat app Zoe's friends use. The rows about Google wait for 0.11.
  - Done when: a note in a pull request says how each one was checked.

## Step 2, the whole Food Almanac and the food badges

*Done when* someone without an account can read all 47 pages and answer every question, the same beef noodle soup brings a different knowledge badge 21 times, and Zoe has stamped the first two chapters herself.

### The book on its own

It needs no account, no database and no AI, so it can go first. Every page says that a dietitian hasn't reviewed it yet.

- [x] **2.1 The first chapter.** Its opening and its seven sections: read, answer, colour in. It is the test of what a section feels like. Home gets a link to the book, and stickers stay in the browser until there is a database.
  - Done when: all seven can be read, and all seven badges coloured in, in the window of a computer and of a phone.
- [x] **2.2 The other 40 sections.** The other five openings and closing lines, the folds that lead to each chapter, the words to tap, and the green that rubs off in *Colours*.
  - Done when: a test opens all 47, finds a drawing or a card for everything that stands up, and answers every question.
- [x] **2.3 Put it back.** A game under the text, with the two sections that are about an order, “Try it” in *Big or small risk*, and the numbers to practise with in *% Daily Value*.
  - Done when: all 47 can be done by dragging, by tapping and from the keyboard, and “Back to the text” always works.
- [x] **2.3b The lesson and its question side by side.** No more steps and no Next. The whole lesson is there from the start on the left, and its badge with the question on the right. On a phone the question comes right under the text.
  - Done when: all 47 fit in a window of 1000 by 636 without scrolling, and the lesson stays the same through a wrong and a right answer.
- [x] **2.3c The contents beside the page.** One folded strip: the cover, the six chapters with the pages of the open one under its name, and Foods, A to Z. On a phone the chapter stays at the top, and “Contents” unfolds the strip. The badge flies there after a right answer.
  - Done when: all 47 still fit in a window of 1000 by 636 without scrolling, any page of the open chapter is one tap away on a computer and two on a phone, and all of it works from the keyboard and with motion turned off.
- [x] **2.3d Answer again.** The question of a coloured badge can be answered again. The badge acts on a card with its words, without a Stop button.
  - Done when: in all 47 the words of the moving picture lie on their card and never touch the question, a second right answer keeps the first date, and all of it works from the keyboard and with motion turned off.
- [x] **2.4 The cover.** Stickers to pick up and throw. The whole page is the cover, and a tapped sticker comes out of the pile with a slip that says what it is.
  - Done when: a sticker for each of the 47 sections and the 36 foods fits, and the drawing stops when nothing moves.
- [x] **2.5 Foods, A to Z.** The 36 foods, each with its small fact and the sections it turns up in. None has a colour yet, because that takes a diary.
  - Done when: `foods` has a matching page on the web and on a phone.
- [x] **2.6 Turning paper.** One component for chapters now, and for past days and tabs later. On a phone that is too slow, it becomes a slide.
  - Done when: a turn that was too slow makes the next one a slide, and with motion turned off the page changes at once.
- [x] **2.7a The picture of the first chapter.** [Take a bowl apart](../content/food-almanac/0-whats-on-the-plate.md#opening-picture-take-a-bowl-apart). Its words are in `content/chapters.json`.
  - Done when: it works from the keyboard, and what the picture shows is also there in words.
- [x] **2.7b The picture of the second chapter.** [Tap a nutrient](../content/food-almanac/1-what-it-does.md#opening-picture-tap-a-nutrient-and-see-which-foods-light-up). It had no picture in the design, so its pull request is also the first look at one. Its words are in `content/chapters.json`.
  - Done when: the same as 2.7a.
- [x] **2.8 The badges act.** All 47, one file each, [loaded only with their section](movement.md#the-badge-that-acts-by-itself). The scenes of the last four chapters came over from the design together with the first 15, because they all stand on the same stage.
  - Done when: each has played from start to end, and with motion turned off its last picture shows at once.

### The book meets the diary

After signing in works.

- [x] **2.9a Stickers that are kept.** Someone who answers in the book gets [an anonymous record for seven days](../product/food-almanac.md#signed-out), and signing in keeps it. `GET /api/badges`. The limit of 20 new records a day for each IP address.
  - Done when: a right answer in Today colours the badge in the book and the other way round, once each, and the four stickers of someone who only read are still there after signing in.
- [x] **2.9b Still waiting.** The cover and the opening of a chapter [name the page a meal brought](../product/food-almanac.md#the-three-parts-of-the-book), and the slip on the cover names the meal.
  - Done when: a badge an entry brought is on the cover until it is coloured in, and nothing from a day with something serious is quoted.
- [x] **2.10 Packages.** Someone who copies the ingredients or a percentage from a package is asked about their own one, in the three sections of [chapter 4](../content/food-almanac/4-shop-and-cook.md) that can. The plan was that Claude copies them. Now code finds them, which costs nothing and leaves the instructions, and so the reading test, as they are.
  - Done when: tests show the question for lists and percentages as people write them, and the one from the book whenever something isn't clear.
- [x] **2.11 The whole badge list.** All 51 rows in Rego, and [a few more things](badge-engine.md#what-goes-in-and-out) that Swift hands over. A badge that is still in pencil comes back when everything else that fits has come up. It didn't wait for 2.10, because no row needs it any more.
  - Done when: the table of [21 bowls](../product/badge-rules.md#what-if-someone-always-eats-beef-noodle-soup) passes in `opa test` and in `swift test`.
- [x] **2.12a Food badges, and nothing new.** The 36 food badges with their small facts, at most three new ones a day, and [the next page of the book](../product/badges.md#when-there-is-no-new-badge) when there is nothing else. At the table, the first food keeps its card, and Today answers its question.
  - Done when: `food-badge` and `next-page` have a matching page, a fourth new food in a day brings no badge, undoing the entry takes its food badge back, and the food on the card is the one Today tells about.
- [x] **2.12b Foods in the book.** Food badges on the cover and in the contents, “I don't eat this”, and Foods, A to Z with its colours and the days they wrote each food.
  - Done when: `foods` has a matching page for someone with a diary, every food badge they have is on the cover, and nothing from a day with something serious is quoted.
- [x] **2.13 The margin.** The line about their own meal, the question to think about, and room to write. `UserSection`. [What is never quoted](../product/food-almanac.md#the-margin) isn't quoted.
  - Done when: a test for each of those cases finds no quote, and a note is still there on another device.
- [x] **2.14 Past days.** Paper that turns to a closed day, older days one at a time, editing a whole day, and foods that shift a little with the pointer.
  - Done when: `past-day` and `past-day-edit` have a matching page, and paper turns with the component of 2.6.
- [x] **2.15a In the light of the meal.** The light of Home on every page, written once: a window by day, a lamp at night. It follows the last meal, and a time they tap.
  - Done when: small text keeps a contrast of 4.5 to 1 at any hour, and without WebGL everything else still works.
- [x] **2.15b One long sheet.** Turning from tab to tab, swiping on a phone, and “Step back” on a computer.
  - Done when: every tab turns to every other one, on a phone that is too slow it slides, and scrolling and selecting text work as before.
- [x] **2.16 The chapter challenge.** Five questions from the pool, the stamp they press themselves, and `PageStamp`. The six stamp drawings come into the repo first.
  - Done when: `question` and `stamp` have a matching page, and someone who leaves before pressing the stamp finds it waiting, also on another device.
- [x] **2.17 Before more friends come.** Go through [Privacy and safety](../product/privacy-and-safety.md) line by line, everything that isn't marked v1.
  - Done when: a note says how each line was checked.
- [x] **2.18a In Safari's engine, on a computer.** Every page, every part one can move and every badge that acts, in WebKit, in a wide window and at the size of a phone.
  - Done when: a note says what was tried, and what was wrong is fixed.
- [ ] **2.18b On a real phone.** No task above waits for this. Try what a computer can't tell: the keyboard over the page, swiping between the tabs, and with a finger throwing a full pile of stickers, turning paper, putting foods back on their mats, rubbing off the green, holding the stamp, and a few badges that act.
  - Done when: a note says what was tried on which phone, and what was wrong is fixed.
- [ ] **2.19 Ask a few friends,** after 2.17. They write two or three meals, read the pages those bring, and read one more page that no meal brought. A few days later, Zoe asks which one they remember.
  - Done when: Zoe knows what they remember, and what to change.

## Step 3, what moves in the last four chapters

One task for each chapter: its picture. The badges of these chapters act since 2.8. The pictures are described in `content/`, but had no picture in the design, so each pull request is also the first look at one. Their words are in `content/chapters.json`.

*Done when* the chapters each have a picture to play with.

- [x] **3.1 Inside your body.** Its picture: [move the time and see how far the meal has got](../content/food-almanac/2-inside-your-body.md#opening-picture-move-the-time-and-see-how-far-the-meal-has-got).
- [x] **3.2 What you can't see.** Its picture: [a bowl of noodles under a magnifying glass](../content/food-almanac/3-what-you-cant-see.md#opening-picture-a-bowl-of-noodles-under-a-magnifying-glass).
- [x] **3.3 Shop and cook.** Its picture: [tap this cup of noodles](../content/food-almanac/4-shop-and-cook.md#opening-picture-tap-this-cup-of-noodles).
Chapter 6 has no task here. Its picture is the headline of 6.2.

Each is done when the picture works from the keyboard and says the same in words, and with motion turned off the end shows at once.

## Step 4, Telegram

*Done when* a friend who got no explanation connects it by following the instructions.

- [x] **4.1 Pictures for a chat.** PNG copies of the 47 outlines and the 100 coloured badges, made by one command. They were meant to lie in the repo. Now the image makes them each time, as it compiles the badge rules, so none can be older than its SVG.
  - Done when: the image has every one of them, and doesn't build when a drawing is missing.
- [x] **4.2 Connecting.** The bot for friends, its webhook, `TelegramLink`, the small page in Settings with its QR code, the line in Today that suggests it, and `/stop`.
  - Done when: a code that was used or is older than ten minutes doesn't connect, a message without our secret is refused, and someone who isn't connected gets the one reply.
- [x] **4.3 Logging by text.** The bot goes through the same `processEntry(id)` as the page, and says what it saved. A late result comes as a second message. The hidden badge Hello, bot.
  - Done when: a message that Telegram sends twice is saved once. The cases of 1.6 and 1.7 get the same answers as on the page, and a photo gets “Words only for now.” The first entry from the chat brings the badge.
- [x] **4.4 A badge and its question.** The outline, the question with a button for each choice, and the coloured badge after a right answer.
  - Done when: a badge coloured in from the chat is coloured in on the page, and pressing a button twice counts once.
- [x] **4.5 Commands.** `/today`, `/badges` and `/undo`. `/week` came with 5.4b.
  - Done when: each answers for the person who sent it and nobody else, and 0.13 covers them.
- [x] **4.6a Questions at mealtimes.** “What did you have for lunch?”, off until someone turns it on, in the chat or in Settings, with every rule under [Telegram bot](../product/telegram.md). `BotPrompt`.
  - Done when: tests with a made-up clock cover each rule, two servers at once ask once, and nobody whose badges are stopped is asked anything. An answer stands at the time of its meal, and “I didn’t eat” never counts as barely eating.
- [x] **4.6b Questions after a meal.** “How did lunch sit?”, two hours after someone ate, also off until they turn it on, with every rule under [Telegram bot](../product/telegram.md).
  - Done when: tests with a made-up clock cover each rule, two servers at once ask once, nobody whose badges are stopped is asked anything, and what they answer belongs to that meal.

## Step 5, the weekly summary and the hidden badges

*Done when* Zoe has logged for a week, and every sentence in the summary matches an entry.

- [x] **5.1 The facts of a week.** Code works them out each time someone asks for a week, and puts them into [fixed sentences](../product/week.md#what-code-says-about-a-week). `GET /api/weeks/{date}`.
  - Done when: a made-up week gives the right facts, two days of entries name no pattern, a pattern lists its three meals, and an undone entry is out of the facts.
- [x] **5.2 The Week page.** Seven folds, the sun to drag, a food to tap, earlier weeks, and the example for someone signed out.
  - Done when: every [Week picture](../design/screens/README.md#week) but `headline` has a matching page.
- [x] **5.3 Claude words it.** A better Claude, only from the facts of 5.1, and [checked](ai.md#the-weekly-summary) word by word. `WeeklySummary` keeps the text, and the job on Monday morning asks for it.
  - Done when: a made-up answer with a wrong number or a wrong quote is thrown away, and the fixed sentences show instead. Undoing an entry makes the text again.
- [x] **5.4a One thing to notice.** [“Keep it in Today”](../product/week.md#the-question-in-today) and “Take it out”. It was meant to be in `WeeklySummary`. Only last week's question can be kept, so one date in `users` is enough.
  - Done when: the question is gone after Sunday, steps aside while a badge asks something, and goes with an entry it needs.
- [x] **5.4b The summary in Telegram.** It also [arrives there](../product/telegram.md) on Monday, and with `/week`. It needs 4.2.
  - Done when: it arrives once.
- [x] **5.5a On paper.** One page that prints well: a day, a week and [everything](../product/week.md#saved-as-a-pdf).
  - Done when: “Save as PDF” in Safari and in Chrome gives pages with nothing cut off, and the week is a table.
- [x] **5.5b The finished book on paper.** The Food Almanac with its stamps and notes, [once all 47 badges are coloured in](../product/food-almanac.md#the-finished-book-on-paper).
  - Done when: “Save as PDF” in Safari and in Chrome gives pages with nothing cut off, and each page has its date and what they wrote in its margin.
- [x] **5.6 The hidden badges.** 15 of [the 17](../product/badges.md#the-17-hidden-badges), decided [in Swift](badge-engine.md#hidden-badges). Hello, bot came with 4.3, and Headline hunter with 6.1. What counts as a try for Third time lucky is [still open](../product/before-v1.md#still-open).
  - Done when: each has a test for when it appears and one for when it doesn't, and nothing on the site says that one is missing.

## Step 6, the newspaper in Level 5

*Done when* there are 12 headlines, reviewed, and Zoe has seen through one in her own summary.

- [x] **6.1 Twelve headlines.** All in `content/headlines.json`. One shows [at the end of a week](../product/week.md#one-made-up-headline) and says it is made up. The hidden badge Headline hunter.
  - Done when: `headline` has a matching page, and seeing through one brings the badge.
- [ ] **6.2 The opening of the last chapter.** [Question a headline](../content/food-almanac/5-weigh-the-evidence.md#opening-picture-question-a-headline): each of the four questions makes one word drop out. It came early, together with the pictures of the other chapters, and doesn't need `headlines.json`. Its words are in `content/chapters.json`.
  - Done when: it works from the keyboard, and with motion turned off the rewritten sentence shows at once, and Zoe has said yes to how it looks.
- [x] **6.3 [The last page](../product/food-almanac.md#the-last-page) of the book.** Tap the bowl until it is the last full stop.
  - Done when: the whole ending can also be read without tapping anything.

## Step 7, going public

*Done when* someone in Canada or the United States whom Zoe has never met writes three entries, signs in, and keeps their diary.

This is v1, after the test with friends. [Before v1](../product/before-v1.md) says what has to be done by then. Some of it is code, and some of it only people can do.

### What only people can do

This can take weeks, so ask early. Of the tasks below, only 7.6, 7.7 and 7.8 wait for it.

| Who | What | Where the answer goes |
| --- | --- | --- |
| A registered dietitian | Reads every lesson, question, food fact and made-up headline | `content/` |
| Professionals | Write four of the [safety messages](../product/safety-messages.md), read the words that bring up two of them, and say whether badges should stay off until the person turns them back on | `product/safety-messages.md` and the word lists |
| A lawyer for both countries | Reads the two privacy pages and the plan of 7.6, and says whether Quebec can be included | `content/pages/`, and the list of places in 7.3 |
| Zoe | Signs the data-processing agreements, checks the trademark, and decides whether the site stays free and what people in the United States see about food labels | [Before v1](../product/before-v1.md) |

### What we build

One setting of the server, `OPEN_TO_EVERYONE`, keeps 7.3 and 7.4 closed until 7.8. So each task can go online once it's ready, and opening the site is one small change.

- [x] **7.1 Pages for search engines.** The home page and all 47 sections [can be read without JavaScript](front-end.md#without-javascript), each with its own title, and a picture for a link in a chat. `sitemap.xml` lists them, and nothing that belongs to a person.
  - Done when: without JavaScript, every section can be read at its own address, and a link to one shows its title and its badge in a chat.
- [x] **7.2 Limits.** [One for the entries](../product/entries.md#limits) of each person a day, and one for the whole site a month. For trials, one for each browser, each IP address and the whole site a day. Each number is a [setting](limits-and-costs.md#limits), and Zoe picked them.
  - Done when: a test reaches each limit, and the words are still saved, and sorted later. Only a new trial isn't saved, once there are too many of them.
- [x] **7.3 Where they live.** [“I live in”](../design/screens/README.md#home), on the slip with the two ticks. Whoever lives somewhere else can read the book.
  - Done when: `elsewhere` has a matching page, and we keep nothing about someone who lives somewhere else.
- [x] **7.4 A table for everyone.** Someone without an invite writes three entries, signs in and has an account. What [the pages say to them today](../product/home-and-sign-in.md#once-the-site-is-open-to-everyone) goes.
  - Done when: the whole way works without an invite, from the table to a second visit, on a phone and on a computer.
- [x] **7.5 An email on Mondays.** It [only says that the summary is ready](../product/week.md#the-email-on-mondays). It's off by default, and a link in it stops it without signing in. Resend sends it, once Zoe has made [its key](deployment.md#putting-it-online).
  - Done when: it comes once, says nothing about what they ate, and none comes while badges are stopped.
- [ ] **7.6 A plan for a data breach.** Who looks where, what we tell whom, and by when. [The page](data-breach.md) is there. A lawyer still has to read it, and the server has to learn how to send the email it needs.
  - Done when: a lawyer has read it.
- [ ] **7.7 The words of other people.** Whatever the dietitian, the professionals and the lawyer change, and the food labels of the United States, if we write them.
  - Done when: no page says any more that nobody has reviewed it.
- [ ] **7.8 Open.** Google [reviews the brand](sign-in.md#what-google-wants-from-us), and the invite links go. Someone goes through [Privacy and safety](../product/privacy-and-safety.md) line by line once more, with everything that is marked v1. The privacy policy calls the site a small test with friends, and says that Zoe tells people herself when we don't have their email address. Neither is true any more on that day. Then Zoe changes the setting.
  - Done when: the line at the top of this step holds.
- [ ] **7.9 Search engines.** Not before Zoe says so, and the site opens without them. Until then every page [asks to be left out](front-end.md#without-javascript). Then `LISTED_IN_SEARCH_ENGINES` becomes true, and Google's Search Console gets the address of `sitemap.xml`.
  - Done when: Google finds a section by its title.
