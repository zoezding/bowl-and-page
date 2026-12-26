# Roadmap

What we build, in what order, and where to read about it.

## The features

A feature gets its folder when we start its spec. Until then this row is all there is, and the order can still change.

| Feature | What it adds | Step | Status |
| --- | --- | --- | --- |
| [`000-first-checks`](000-first-checks/spec.md) | Nothing visitors see. It tries the two parts we are least sure of, and runs the server on its owner's computer | Before 0 | In progress |
| [`000-first-badge`](000-first-badge/spec.md) | The best moment of the site on one page: write a meal, find a badge, colour it in. Only its owner uses it, on her own computer | Before 0 | In progress |
| [`001-foundation`](001-foundation/spec.md) | Invites, a three-entry trial, Google sign-in, keeping, exporting and deleting your entries | 0 | Spec, [plan](001-foundation/plan.md) and [tasks](001-foundation/tasks.md) written |
| `002-log-a-meal` | Turning a sentence into foods, feelings and claims. Emergencies and other surprises | 1 | Planned |
| `003-badges` | Finding a badge, its question, colouring it in | The small slice, then 2 | Planned |
| `004-field-notes` | The Food Almanac, with your own meals in it | 2 | Planned |
| `005-reviews` | Chapter challenges, and what happens when there is no new badge | 2 | Planned |
| `006-telegram` | Logging from Telegram, and the bot's questions | 4 | Planned |
| `007-week` | The weekly summary and the hidden badges | 5 | Planned |
| `008-open-to-everyone` | What v1 needs before anyone can sign up | 7 | Later |

Steps 3 and 6 mostly bring more lessons. Those are not a feature: they are pull requests that add files to [`content/`](../content/README.md).

## Where to read about each

Read these before you write the spec of a feature.

| Feature | What people can do | How we build it | How it looks |
| --- | --- | --- | --- |
| `001-foundation` | [Home and signing in](../product/home-and-sign-in.md), [Privacy and safety](../product/privacy-and-safety.md), [Privacy policy](../product/privacy-policy.md) | [Signing in](../architecture/sign-in.md), [Data](../architecture/data.md), [Deployment](../architecture/deployment.md) | [Home](../design/screens/README.md#home), [Invites](../design/screens/README.md#invites), [Sign in](../design/screens/README.md#sign-in), [Settings](../design/screens/README.md#settings) |
| `002-log-a-meal` | [Entries](../product/entries.md), [Safety messages](../product/safety-messages.md) | [The path of an entry](../architecture/entry-flow.md), [AI](../architecture/ai.md), [Jobs](../architecture/jobs.md) | [Today](../design/screens/README.md#today) |
| `003-badges` | [Badges](../product/badges.md), [Badge rules](../product/badge-rules.md), [Movement](../product/movement.md) | [Badge engine](../architecture/badge-engine.md), [Content files](../architecture/content-files.md), [Movement](../architecture/movement.md) | [Today](../design/screens/README.md#today) |
| `004-field-notes` | [Food Almanac](../product/food-almanac.md) | [Content files](../architecture/content-files.md), [Movement](../architecture/movement.md), [Front end](../architecture/front-end.md) | [Food Almanac](../design/screens/README.md#food-almanac) |
| `005-reviews` | [Badges](../product/badges.md#how-to-earn-a-knowledge-badge) | [API](../architecture/api.md), [Movement](../architecture/movement.md) | [Chapter challenge](../design/screens/README.md#chapter-challenge) |
| `006-telegram` | [Telegram bot](../product/telegram.md) | [Telegram](../architecture/telegram.md), [Jobs](../architecture/jobs.md) | [Settings](../design/screens/README.md#settings) |
| `007-week` | [The weekly summary](../product/week.md), [Hidden badges](../product/badges.md#the-17-hidden-badges) | [AI](../architecture/ai.md#the-weekly-summary), [Jobs](../architecture/jobs.md) | [Week](../design/screens/README.md#week) |
| `008-open-to-everyone` | [Before v1](../product/before-v1.md) | [Decisions](../architecture/decisions.md#not-in-v0), [Limits and costs](../architecture/limits-and-costs.md) | |

## The steps

Steps 0 to 6 are all v0. After step 1, two or three friends try one small slice, and after step 2 a few more are invited. From then on, each finished step goes live. Step 7 is v1, open to everyone.

- **Design.** Today, the Food Almanac and Week first, using the 100 badges that are already drawn. *Done when* Zoe has seen it on a phone and says yes.
- **Step 0, the foundation.** The trial, invite links, Google sign-in, the database, deploying and backups. *Done when* trial entries are still there after signing in, two accounts can't see each other's things, nobody without an invite can sign in, and every case under [When something goes wrong](../product/home-and-sign-in.md#from-trial-to-sign-in) has been tried. The row that needs AI waits for step 1.
- **Step 1, logging.** One sentence becomes a meal, a feeling or a claim. *Done when* most of 50 real sentences need no correction, and two sentences for each case under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected) give what the table says.
- **Between steps 1 and 2, one small slice from start to end.** Only the nine sections on the [trial list](../product/badge-rules.md#what-the-three-trial-entries-find) with one question each, all the way from writing a sentence to colouring a badge in. No chapter challenge and no complex movement yet. Emergencies, Safety and the privacy notice come before any friend gets a link. *Done when* two or three friends have each written three entries, found badges and answered a question.
- **Step 2, the first two chapters and the food badges.** 15 knowledge badges with 15 sections of the Food Almanac. The seven more that the trial list needs: Iron, Bones, Colours, Link or cause, and Hunger has many causes, What keeps you full and The route from Level 2. The small facts of the 36 food badges. The cover of the Food Almanac, and Foods, A to Z at the back. Also questions, the chapter challenge, and the replies for when there is no new badge. *Done when* the same beef noodle soup, written ten times over several days, finds a new knowledge badge every time, and Zoe has stamped the first two chapters herself. Then finish the v0 parts of [Privacy and safety](../product/privacy-and-safety.md) before sending invites. Ask a few friends to write two or three meals, then read one section with an example and one with their own meal. A few days later, ask which one they remember.
- **Step 3, the third chapter.** The remaining five knowledge badges and sections of Level 2, which makes all eight. *Done when* the same beef noodle soup still finds something new the 18th time.
- **Step 4, Telegram.** The bot, the suggestion in Today and the small page in Settings. *Done when* a friend who got no explanation connects it by following the instructions.
- **Step 5, the weekly summary and the hidden badges.** *Done when* Zoe has logged for a week, and every sentence in the summary matches an entry.
- **Step 6, the last three chapters.** The remaining 20 knowledge badges and 20 sections. Once Level 5 is on the site, the weekly summary gets its made-up headline, and only then can the hidden badge Headline hunter be found. *Done when* the same beef noodle soup still finds something new the 21st time.
- **Step 7, going public.** This is v1. Finish [Before v1](../product/before-v1.md), then open it to everyone.
