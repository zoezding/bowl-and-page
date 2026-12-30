# Overview

Everything Bowl & Page does, and what it will never do. How we build it is in [`architecture/`](../architecture/architecture.md), and how it looks is in [`design/`](../design/README.md).

Zoe, its owner, first wrote this in Chinese. Since 26 December 2026 these pages are the ones that count.

| Page | What it holds |
| --- | --- |
| This one | What it is, its pages, and the words we use |
| [Entries](entries.md) | What happens when someone writes a sentence, expected or not |
| [Badges](badges.md) | The 100 badges, and how to earn one |
| [Badge rules](badge-rules.md) | Which badge comes next |
| [Food Almanac](food-almanac.md) | The book: its parts, its sections, and the two things it shares with the diary |
| [Home and signing in](home-and-sign-in.md) | The table of food, invites, the trial and accounts |
| [The weekly summary](week.md) | What it shows every Monday |
| [Telegram bot](telegram.md) | Connecting it, and what it says |
| [Movement](movement.md) | What moves, and when |
| [Privacy and safety](privacy-and-safety.md) | What we promise people, and what we do when an entry sounds serious |
| [Safety messages](safety-messages.md) | The exact words for those entries |
| [Privacy policy](privacy-policy.md) | The two privacy pages of the site |
| [Before v1](before-v1.md) | What has to be done before it opens to everyone, and what is still undecided |

What comes first and what comes next is in the [build order](../architecture/build-order.md).

## What is online

Since 29 December 2026, only what works without an account: the table of food, the whole [Food Almanac](food-almanac.md) with its questions and stickers, and the example week. Zoe stopped working on the diary. [How that works](../architecture/deployment.md#without-a-server). These pages still describe all of it, with the diary.

## What this is

Bowl & Page is a public website. You jot down what you ate and how you felt, and that brings a badge, still in pencil. Behind every badge is one piece of nutrition knowledge, and a right answer colours it in. All of them together are a book that anyone can read. Logging feels like keeping a diary, and learning feels like colouring in.

We are building **v0, a test with friends**: a live site, but only for people who got an invite, and all of it free. **v1** is the version that opens to everyone. What v1 needs is in [Before v1](before-v1.md). The site is in English only.

**Why build it**

1. To make a real product, have fun with vibe coding, and show it off to friends.
2. To practise Swift.

**When it has worked:** a friend picks up their phone and, without any explaining, writes one sentence, sees a badge fly out and colours it in. For the Swift half, its owner can say what every file does. There is no target for how many people keep using it.

**v0 does**

- One box to write in, at any time. If you don't say when, it means now.
- 100 badges. A meal brings a badge, and a right answer colours it in and puts it on the cover of the Food Almanac. Behind them are 47 nutrition concepts in six levels.
- The Food Almanac, a small textbook that is open to everyone from the first day. It has six chapters and shares the 47 concepts with the badges. The cover holds the badges you collected, and the back lets you look things up by food.
- A summary every week.
- The site works on a phone and on a computer, and you can also log through a Telegram bot.

**Maybe in v1 or v2**

- Lessons [told with your own meals](food-almanac.md#later-told-with-your-own-meals)
- Meal plans, photos, blood sugar, an MCP server, and a chat that goes back and forth

**Never**

- Calories, weight or weight-loss goals
- Scores for a meal, or red and green labels
- Streaks that drop to zero, or leaderboards
- A sign-in for dietitians. To show a dietitian something, you can export it

The whole app has one rule above all others: **badges reward logging, noticing and learning. They never look at whether you ate well.**

## A day with it

1. **Write one sentence** about what you ate or how you felt.
2. **AI sorts it and it's saved.** If you don't say when, it means now.
3. **It brings a badge.** A pencil outline flies out of the sentence, with one question.
4. **Answer the question.** When it can, it’s about your own meal.
5. **The badge is coloured in** once you're right. After a wrong answer you can choose again right away.
6. **It is stamped with the date.** The next meal brings the next badge.

On a day you don't want to learn, you can just log. A question can be skipped. The badge stays in pencil, and you can answer it later. On a day you only want to read, the whole book is open.

## The pages

There are eight pages, designed for a phone first and then widened for a computer. The style is quiet and simple, like a paper diary. A badge is a pencil outline until a right answer colours it in and dates it. There is one set of colours, wine and butter, with a light paper cover, and the page with the badge turns butter after a right answer. The values are in [`design/palette.css`](../design/palette.css).

| Page | What is on it |
| --- | --- |
| Home | The first line is “Every bowl has a page”, and the one under it is “A food diary that explains what’s on your plate.” [Without the diary](../architecture/deployment.md#without-a-server), it says “A small book” instead. It doesn't sell itself as easy logging or as a Duolingo. The picture is a table of food. The empty plate in the middle holds the title and a box where you can write three entries without an account, and you can pick up the foods around it. Details are under [Home: a table of food](home-and-sign-in.md#home-a-table-of-food) |
| Sign in | How many entries you tried and how many badges you have, and one “Continue with Google” button |
| Today | The box, today's entries, the badge it brought and its question. On a phone, the question comes right after the sentence. Without Telegram connected, one line suggests it |
| Food Almanac | The cover, six chapters of lessons with a question each, margins, one picture to play with in each chapter, and Foods, A to Z at the back. All of it can be read without an account |
| Chapter challenge | Five questions about one chapter |
| Week | The weekly summary. You can look at earlier ones, and export a day or a week |
| Connecting Telegram, inside Settings | Three steps, a QR code and the state of the connection |
| Settings | Google account, time zone, Telegram, mealtimes, bot questions, [what we remember](privacy-and-safety.md#safety), exporting everything, signing out and deleting the account. For someone whose badges were stopped, the first row turns them back on |

Every settled state has a picture in [`design/screens/`](../design/screens/README.md).

## Words we use

Use the same word on these pages, in the code and on the site.

| Word | What it means |
| --- | --- |
| Entry | One thing someone wrote, kept exactly as written |
| Meal, feeling, claim | What an entry can hold. A claim is something they heard, such as "green tea helps you live longer" |
| Badge | A drawing you collect. Knowledge badges (47) teach something, food badges (36) mark a first time, hidden badges (17) are a surprise |
| Section | One lesson. Every section has one knowledge badge, with the same `id` |
| Chapter | One of the six parts of the Food Almanac. `badges.json` calls it `page` |
| In pencil | A knowledge badge whose question hasn't been answered right yet. All 47 start like this |
| Bring | What an entry does with a badge: "Beef brings Iron" |
| Chapter challenge | Five questions about one chapter. Four right earns the chapter's stamp |
| Trial | Up to three entries without an account, kept for seven days |
| Invite | A link Zoe makes for one friend. It opens the table with a name tag: their name and a line from her |
