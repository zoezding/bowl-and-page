# Decisions

What we chose and why. Zoe settled all of these between 24 and 26 December 2026. To change one, edit it here in its own pull request and say why.

## What we build with

| Choice | Why | What it costs |
| --- | --- | --- |
| Swift for the server, with Hummingbird 2 | Its owner wants to practise Swift | Fewer ready-made parts than other languages |
| React, TypeScript and Vite for the page | Tapping words to answer, stamping, and colour spreading over a page all change it in place, which suits components | Two languages. [`openapi.yaml` keeps them in step](front-end.md#how-we-write-it) |
| Our own code for everything that moves, with no animation library | The settled design uses only CSS and code of its own, so we can carry it over. A past day turns with one tap and is no longer pulled by hand, which is what we wanted the library Motion for | We write and test it ourselves |
| DigitalOcean for the server and the database, both in Toronto | A push to GitHub deploys the site, and the database can [go back to any moment in the last 7 days](https://docs.digitalocean.com/products/databases/postgresql/details/limits/) | About US$20 a month for the two. Moving to a Mac mini at home later isn't a good idea once the site is public: a power or network cut there would stop it for everyone |
| Claude reads entries, starting with Haiku 5.5, behind a Swift protocol | A small model may be enough. [50 sentences](ai.md#choosing-the-model) decide. If it isn't good enough, we use a larger Claude | We measure before we trust it |
| Badge rules in Rego, run by swift-opa | Rules stay apart from the program, so changing one doesn't touch Swift | One more language, and swift-opa isn't at 1.0 yet. [There is a way back](badge-engine.md#if-swift-opa-lets-us-down) |
| Lessons and questions in the repo, not in the database | Every changed word can be found again, and a dietitian reviews these same files. The database needs four tables fewer | A new lesson needs a deploy |
| Code fills the blanks in a lesson, not AI | Reading the entry already gives us the dish, the foods, and whether the name is plural. That is enough, and the result is the same every time | |
| The `Entry` table is its own queue | An entry and its next step are saved together, so a restart loses nothing | We write the retries ourselves |
| No swift-jobs, no Redis, no second machine | [One small loop](jobs.md) in the server is enough for v0 | |
| SQL by hand, no ORM | We can read every query | More typing |
| PDFs come from the browser's own "Save as PDF" in v0 | We only make one page that prints well | One more click for the reader |
| No email in v0 | Nothing needs it yet. In v1 we start with Resend, which sends [3,000 a month for free](https://knock.app/email-api-benchmarks/compare/postmark-vs-resend) | |
| No limit on entries in v0 | Only friends use it. v1 sets one | A bug could keep spending money, so [the AI provider has a monthly cap](limits-and-costs.md) |

## What the product spec left open

Questions that came up while planning, and what we do.

| Question | What we do |
| --- | --- |
| Someone mentioned a pregnancy, diabetes or a medicine, and some lessons should only use the example from then on. Where do we remember that? | In a table of its own, `HealthNote`. Settings shows what is in it, and anything can be deleted at any time |
| Badges and reminders stop after someone writes about making themselves vomit and similar things. When do they come back? | Never by themselves. The person turns them back on in Settings. Before v1, a professional looks at whether this is right |
| We said "Saved. Still sorting it out.", and later it turns out the sentence has nothing to do with food | Keep the words and give no badge. Once we said it's saved, we don't delete it |
| They wrote "lunch" without a time | Use the mealtime they set. If they never set one, 8:00, 12:00 and 18:00 |
| People answer by tapping their own words. What if those aren't in English? | Three buttons instead, with the choices in English |
| In v0, people without an invite can read lessons and answer questions. Do we keep the badges they get? | Yes, like someone on trial. We make an anonymous record only when they reach a question, and delete it after seven days. There is [a limit for each IP address](limits-and-costs.md#limits), so nobody can keep filling our database |
| Today someone adds a meal from yesterday. Which day does it go on? | Yesterday, in the diary and in Week alike. Today answers with one line that says which day it was saved to, and the question still comes up in Today. If one entry covers two days, both days show that line |
| Someone signed in without a trial and goes to connect Telegram first, so they haven't ticked the two boxes yet | The small Telegram page in Settings asks for both ticks, and only then shows the button to connect |
| Foods we don't recognise should be looked at every week, but a friend wrote those words | The list only has the food words and how often each came up. It doesn't say who wrote them, and never shows the whole entry. The [privacy policy](../product/privacy-policy.md) says so |

## Not in v0

- Working offline, and installing the site on a phone's home screen.
- Ready-made pages for search engines. Before v1 opens, we build the home page and the example version of 35 lessons ahead of time. The 12 uncut sections only get their title, their one line and their first sentence.
- A separate test site. We test on our own computer, with PostgreSQL in Docker.
