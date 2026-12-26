# Overview

The map of the whole product. Each feature's own folder has the detail.

## What it is

Bowl & Page is a food diary that teaches you nutrition. You write what you ate in one sentence. That finds a badge, the badge asks one question, and a right answer fills it with colour. The lessons behind the badges make up a book, the Food Almanac, where your own meals replace the examples.

We are building **v0**: a live site for friends who were sent an invite. It is free and in English only. **v1** opens it to everyone in Canada and the United States.

## The pages

| Page | What it is for |
| --- | --- |
| Home | Write a first meal without an account |
| Sign in | Keep what you wrote, with Google |
| Today | Write, and answer the question your meal brings |
| Food Almanac | The book: a cover of collected badges, six chapters, and foods from A to Z |
| Page challenge | Five questions about one chapter |
| Week | A summary of the past week |
| Settings | Account, time zone, export and delete, and connecting Telegram |

How each one looks: [design/screens](../design/screens/README.md).

## The features, in order

A feature gets its folder when we start its spec. Until then this row is all there is, and the order can still change.

| Feature | What it adds | Status |
| --- | --- | --- |
| [`001-foundation`](001-foundation/spec.md) | Invites, a three-entry trial, Google sign-in, keeping, exporting and deleting your entries | Spec, [plan](001-foundation/plan.md) and [tasks](001-foundation/tasks.md) in review |
| `002-log-a-meal` | Turning a sentence into foods, feelings and claims. Emergencies and other surprises | Planned |
| `003-badges` | Finding a badge, its question, colouring it in | Planned |
| `004-field-notes` | The book, with your own meals in it | Planned |
| `005-reviews` | Reviews, page challenges, and what happens when there is no new badge | Planned |
| `006-telegram` | Logging from Telegram, and the bot's questions | Planned |
| `007-week` | The weekly summary and the hidden badges | Planned |
| `008-open-to-everyone` | What v1 needs before anyone can sign up | Later |

More lessons are not a feature. They are pull requests that add files to [`content/`](../content/README.md).

[`000-first-checks`](000-first-checks/spec.md) comes before all of them. It adds nothing visitors see: it tries the two parts we are least sure of, and runs the server on its owner's computer.

## Words we use

Use the same word in specs, code and on the site.

| Word | What it means |
| --- | --- |
| Entry | One thing someone wrote, kept exactly as written |
| Meal, feeling, claim | What an entry can hold. A claim is something they heard, such as "green tea helps you live longer" |
| Badge | A drawing you collect. Knowledge badges (47) teach something, food badges (36) mark a first time, hidden badges (17) are a surprise |
| Section | One lesson. Every section has one knowledge badge, with the same `id` |
| Chapter | One of the six parts of the Food Almanac. `badges.json` calls it `page` |
| Review | A question about a badge you already have, some days later |
| Page challenge | Five questions about one chapter |
| Trial | Up to three entries without an account, kept for seven days |
| Uncut section | One of the 12 sections you can only read in full after signing in |
| Invite | A link Zoe makes for one friend. It opens the table with a name tag: their name and a line from her |
