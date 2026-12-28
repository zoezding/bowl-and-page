# Decisions

What we chose and why. Zoe settled all of these between 24 and 27 December 2026. To change one, edit it here in its own pull request and say why.

## What we build with

| Choice | Why | What it costs |
| --- | --- | --- |
| Swift for the server, with Hummingbird 2 | Its owner wants to practise Swift | Fewer ready-made parts than other languages |
| React, TypeScript and Vite for the page | Tapping words to answer, stamping, and colour spreading over a page all change it in place, which suits components | Two languages. [`openapi.yaml` keeps them in step](front-end.md#how-we-write-it) |
| Our own code for everything that moves, with no animation library | The settled design uses only CSS and code of its own, so we can carry it over. A past day turns with one tap and is no longer pulled by hand, which is what we wanted the library Motion for | We write and test it ourselves |
| DigitalOcean for the server and the database, both in Toronto | A push to GitHub deploys the site, and the database can [go back to any moment in the last 7 days](https://docs.digitalocean.com/products/databases/postgresql/details/limits/) | About US$20 a month for the two. Moving to a Mac mini at home later isn't a good idea once the site is public: a power or network cut there would stop it for everyone |
| Claude Haiku 5.5 reads entries, behind a Swift protocol | It costs the least, and missed nothing serious in [a test with made-up sentences](ai.md#choosing-the-model) | It gets one sentence in five wrong somewhere. Zoe accepts that, to go live soon and at a low cost |
| Badge rules in Rego, run by swift-opa | Rules stay apart from the program, so changing one doesn't touch Swift | One more language, and swift-opa isn't at 1.0 yet. [There is a way back](badge-engine.md#if-swift-opa-lets-us-down) |
| Lessons and questions in the repo, not in the database | Every changed word can be found again, and a dietitian reviews these same files. The database needs four tables fewer | A new lesson needs a deploy |
| The book is open and the same for everyone. The diary only brings people to a page, and a right answer only colours it in | Before, how a page looked depended on what they had found, whether they were signed in and which meals they wrote. That was the most complicated part of the whole site. Changed on 26 December 2026 | Less of a reason to sign in, and the text doesn't mention their own meals. That can be [added later](../product/food-almanac.md#later-told-with-your-own-meals) |
| Code fills the blanks in a question, not AI | Reading the entry already gives us the dish, the foods, and whether the name is plural. That is enough, and the result is the same every time | |
| The `Entry` table is its own queue | An entry and its next step are saved together, so a restart loses nothing | We write the retries ourselves |
| No swift-jobs, no Redis, no second machine | [One small loop](jobs.md) in the server is enough for v0 | |
| SQL by hand, no ORM | We can read every query | More typing |
| PDFs come from the browser's own "Save as PDF" in v0 | We only make one page that prints well | One more click for the reader |
| The server writes the words of a page into its HTML, for search engines | It has all the words already, and writes the preview of an invite the same way. The first plan was to build the home page and all 47 lessons ahead of time, which needs a second build step. Changed in task 7.1 | [These pages](front-end.md#without-javascript) are plainer than the real ones, and a new part of a lesson has to go into both |
| Resend sends our emails, from v1 on | v0 needs none. It sends [3,000 a month for free](https://resend.com/pricing), and one short request is all it takes, so we need no library for it | Only 100 of them on one day, and [all of ours go out on Mondays](limits-and-costs.md) |
| [The limits](limits-and-costs.md#limits) stop Claude, and not the diary | Whoever writes more than Claude may read loses nothing. Only a new trial can be refused | Entries can wait until the next day, or until the next month |

## Not in v0

- Working offline, and installing the site on a phone's home screen.
- A separate test site. We test on our own computer, with PostgreSQL in Docker.
