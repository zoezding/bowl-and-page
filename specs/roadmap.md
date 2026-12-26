# Roadmap

What we build, in what order, and where to read about it.

## The features

A feature gets its folder when we start its spec. Until then this row is all there is, and the order can still change.

| Feature | What it adds | Step | Status |
| --- | --- | --- | --- |
| [`000-first-checks`](000-first-checks/spec.md) | Nothing visitors see. It tries the two parts we are least sure of, and runs the server on its owner's computer | Before 0 | In progress |
| [`000-first-badge`](000-first-badge/spec.md) | The best moment of the site on one page: write a meal, see which badge it brings, colour it in. Only its owner uses it, on her own computer | Before 0 | In progress |
| [`001-foundation`](001-foundation/spec.md) | Invites, a three-entry trial, Google sign-in, keeping, exporting and deleting your entries | 0 | Spec, [plan](001-foundation/plan.md) and [tasks](001-foundation/tasks.md) written |
| `002-log-a-meal` | Turning a sentence into foods, feelings and claims. Emergencies and other surprises | 1 | Planned |
| `003-badges` | An entry brings a badge, its question, colouring it in | The small slice, then 2 | Planned |
| `004-food-almanac` | The whole Food Almanac, open to everyone, with a question on every page | 2, its last movements in 3 and 6 | Planned |
| `005-challenges` | Chapter challenges, and what happens when there is no new badge | 2 | Planned |
| `006-telegram` | Logging from Telegram, and the bot's questions | 4 | Planned |
| `007-week` | The weekly summary and the hidden badges | 5 | Planned |
| `008-open-to-everyone` | What v1 needs before anyone can sign up | 7 | Later |

All 47 lessons go live together in step 2. A correction to one is not a feature: it is a pull request that changes [`content/`](../content/README.md).

## Where to read about each

Read these before you write the spec of a feature.

| Feature | What people can do | How we build it | How it looks |
| --- | --- | --- | --- |
| `001-foundation` | [Home and signing in](../product/home-and-sign-in.md), [Privacy and safety](../product/privacy-and-safety.md), [Privacy policy](../product/privacy-policy.md) | [Signing in](../architecture/sign-in.md), [Data](../architecture/data.md), [Deployment](../architecture/deployment.md) | [Home](../design/screens/README.md#home), [Invites](../design/screens/README.md#invites), [Sign in](../design/screens/README.md#sign-in), [Settings](../design/screens/README.md#settings) |
| `002-log-a-meal` | [Entries](../product/entries.md), [Safety messages](../product/safety-messages.md) | [The path of an entry](../architecture/entry-flow.md), [AI](../architecture/ai.md), [Jobs](../architecture/jobs.md) | [Today](../design/screens/README.md#today) |
| `003-badges` | [Badges](../product/badges.md), [Badge rules](../product/badge-rules.md), [Movement](../product/movement.md) | [Badge engine](../architecture/badge-engine.md), [Content files](../architecture/content-files.md), [Movement](../architecture/movement.md) | [Today](../design/screens/README.md#today) |
| `004-food-almanac` | [Food Almanac](../product/food-almanac.md) | [Content files](../architecture/content-files.md), [Movement](../architecture/movement.md), [Front end](../architecture/front-end.md) | [Food Almanac](../design/screens/README.md#food-almanac) |
| `005-challenges` | [Badges](../product/badges.md#how-to-earn-a-knowledge-badge) | [API](../architecture/api.md), [Movement](../architecture/movement.md) | [Chapter challenge](../design/screens/README.md#chapter-challenge) |
| `006-telegram` | [Telegram bot](../product/telegram.md) | [Telegram](../architecture/telegram.md), [Jobs](../architecture/jobs.md) | [Settings](../design/screens/README.md#settings) |
| `007-week` | [The weekly summary](../product/week.md), [Hidden badges](../product/badges.md#the-17-hidden-badges) | [AI](../architecture/ai.md#the-weekly-summary), [Jobs](../architecture/jobs.md) | [Week](../design/screens/README.md#week) |
| `008-open-to-everyone` | [Before v1](../product/before-v1.md) | [Decisions](../architecture/decisions.md#not-in-v0), [Limits and costs](../architecture/limits-and-costs.md) | |

## The steps

Steps 0 to 6 are all v0. After step 1, two or three friends try one small slice, and after step 2 a few more are invited. From then on, each finished step goes live. Step 7 is v1, open to everyone.

- **Design.** Today, the Food Almanac and Week first, using the 100 badges that are already drawn. *Done when* Zoe has seen it on a phone and says yes.
- **Step 0, the foundation.** The trial, invite links, Google sign-in, the database, deploying and backups. *Done when* trial entries are still there after signing in, two accounts can't see each other's things, nobody without an invite can sign in, and every case under [When something goes wrong](../product/home-and-sign-in.md#from-trial-to-sign-in) has been tried. The row that needs AI waits for step 1.
- **Step 1, logging.** One sentence becomes a meal, a feeling or a claim. *Done when* most of 50 real sentences need no correction, and two sentences for each case under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected) give what the table says.
- **Between steps 1 and 2, one small slice from start to end.** Only the [first nine](../product/badge-rules.md#first-nine-that-surprise) sections with one question each, all the way from writing a sentence to colouring a badge in. No chapter challenge and no complex movement yet. Emergencies, Safety and the privacy notice come before any friend gets a link. *Done when* two or three friends have each written three entries, and answered a question that one of them brought.
- **Step 2, the whole Food Almanac and the food badges.** All 47 sections, open to everyone, each with its three steps and its question. The cover, the six chapters with their opening texts and challenges, and Foods, A to Z at the back. The [whole list](../product/badge-rules.md#the-list) that says which badge an entry brings, the line in the margin, the small facts of the 36 food badges, and the replies for when there is no new badge. The badge animations and the opening pictures of the first two chapters. *Done when* someone without an account can read all 47 pages and answer every question, the same beef noodle soup brings a different knowledge badge 21 times, and Zoe has stamped the first two chapters herself. Then finish the v0 parts of [Privacy and safety](../product/privacy-and-safety.md) before sending invites. Ask a few friends to write two or three meals and read the pages they bring, and to read one more page that no meal brought. A few days later, ask which one they remember.
- **Step 3, what moves in the last four chapters.** The other 32 badge animations, and the opening pictures of chapters 3 to 6. Until then, a right answer there colours the badge in and stamps it, and that's all. *Done when* every one of the 47 badges acts out its lesson on a real phone.
- **Step 4, Telegram.** The bot, the suggestion in Today and the small page in Settings. *Done when* a friend who got no explanation connects it by following the instructions.
- **Step 5, the weekly summary and the hidden badges.** *Done when* Zoe has logged for a week, and every sentence in the summary matches an entry.
- **Step 6, the newspaper in Level 5.** The opening where words drop out of a headline, the bowl on the last page of the book, and the made-up headline in the weekly summary. Only then can the hidden badge Headline hunter be found. *Done when* there are 12 headlines, reviewed, and Zoe has seen through one in her own summary.
- **Step 7, going public.** This is v1. Finish [Before v1](../product/before-v1.md), then open it to everyone.
