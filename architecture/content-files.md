# Content files

Lessons, questions, foods and replies are files in [`content/`](../content/README.md). The server reads them when it starts. A guide for the people who write them is in that folder, and says which files are there already.

The lessons, questions and foods were written as pages first, in [`content/food-almanac/`](../content/food-almanac/README.md), with the reasons behind them. The files below are made from those pages.

| File | What it holds |
| --- | --- |
| `sections/` | 47 sections. Each has its one line, the text, the question, the meals that fit, its sources, and the date they were checked. Also its mats and what stands on them, the words of its animation, and the health notes that keep the question on the example. The second version of the text, told with the reader's own meals, waits there [for later](../product/food-almanac.md#later-told-with-your-own-meals) |
| `chapters.json` | How each of the six chapters opens and closes, and the words of its picture to play with |
| `questions.json` | 94 spare questions and 45 challenge questions |
| `foods.json` | 182 foods, one line each, with what each brings and the food badge it counts for. The drawing of that badge stands on the page in Today. The notes in the [food table](../content/food-almanac/foods.md) are fixed fields, such as dark green, counts as a bean, fat you can see, or whole grain. Questions and the [badge rules](../policy/README.md) read them |
| `badges/badges.json` | 100 badges: chapter and drawings |
| `food-facts/food-facts.json` | One small fact for each of the 36 food badges, and the 16 questions on the home page |
| `headlines.json` | 12 made-up headlines, one for each week, in the order they show. After the last one they start again. Each has its question, what it leaves out, an accurate way to put it, and the section it leads to |
| `replies.json` | Every fixed reply. Their words are in [Entries](../product/entries.md#when-an-entry-is-something-unexpected) and [Safety messages](../product/safety-messages.md), those of the bot in [Telegram bot](../product/telegram.md), and those of the email in [The weekly summary](../product/week.md#the-email-on-mondays) |
| `emergency.json` | The emergency line, the words that bring it up, and sentences to test them with. The browser and the server read the same file |
| `crisis.json` | The same for someone who doesn't want to live |
| `table.json` | The 16 foods on the table of the home page, each with the words that put it on the plate. Only the page reads those words. What a meal really holds, Claude says after it was sent |
| `example-week.json` | The made-up week for whoever isn't signed in, in the shape of `GET /api/weeks/{date}`. Only the page reads it, so nobody who is signed out asks the server for a week. The dates are from January 2027, and nothing on the page says the year |
| `pages/` | Privacy policy and Your health data, as plain HTML, so we need no library to show them |

Which section looks for what in a meal is in [Which section uses which column](../content/food-almanac/foods.md#which-section-uses-which-column). The badge engine follows it, and so does the line in the margin. The order of the list is in [Badge rules](../product/badge-rules.md#the-list).

## English that still sits in the design code

These words are written into the code of `design/canvas/Notes-Web.dc.html` and `Act.dc.html`. The site has to read them from `sections/`. Otherwise one changed sentence means several changed files, and a dietitian never sees all the words.

| Name in the code | What it holds | In `sections/` yet? |
| --- | --- | --- |
| `FIT` | The blanks of each text, for later | Yes, as `own` |
| `Act` | The words in the animations | Yes, as `animation`, and the site reads them from there |
| `MAP` | The mats, and which sentence makes a food stand up | Yes, as `mats`, and as `crowd` for *Big or small risk* |

## Checks

They run on every push, and nothing goes live while one fails.

- All 47 sections have a badge, two spare questions, a source and a checked date.
- An example is at most 80 words and the one line at most 10. The text with their own meals can run a little longer. None of the words we never use appears.
- Every question has its other choices, and a hint for a wrong answer.
- The right answer and the other choices of every question agree with the food table.
- Every blank has an example that fills it.
- The examples and the spare questions say the same as the pages in `food-almanac/`.

When a fact in a lesson changes, one sentence says what changed. The note about updates in the margin of the book comes from there.
