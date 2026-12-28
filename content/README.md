# Content

What the site teaches, kept as files so that every change can be reviewed. The server reads them when it starts.

## What goes here

| File | What it holds | Comes with |
| --- | --- | --- |
| [`badges/`](badges/README.md) | The drawings and names of the badges | Here now: all 100 |
| `pages/` | Privacy policy, and how we handle health data. [Which words go in](../product/privacy-policy.md) | Here now, and on the site |
| `table.json` | The foods on the home page: `id`, name, picture, and the words that put it on the plate. One of each is enough, such as `egg`: an s or es at the end counts too | Here now: all 16 |
| `emergency.json` | The emergency reply, the phrases that bring it up, and examples to test them | Here now, and on the site |
| `crisis.json` | The same for someone who doesn't want to live | Here now, and on the site |
| `foods.json` | Every food we recognise, its group, nutrients, food badge, other names and notes | Here now, and on the site |
| `replies.json` | What the site answers when it doesn't save an entry, and the other five [safety messages](../product/safety-messages.md). In those, `**` stands around what is bold, and `[name](address)` is a link. Also what our [Telegram bot](../product/telegram.md) and [the email on Mondays](../product/week.md#the-email-on-mondays) say | Here now, and on the site |
| [`sections/`](sections/README.md) | The 47 lessons, each with its first question | Here now, and on the site |
| `chapters.json` | How each of the six chapters opens and closes | Here now, and on the site |
| [`food-almanac/`](food-almanac/README.md) | The text of the book as it was written: six chapters, 94 spare questions, the food table and the writing rules | Here now |
| `example-week.json` | The made-up week that whoever isn't signed in sees in Week, in the shape of an answer from the API. It is built into the page. A test checks that it says about these meals what [code would say](../product/week.md#what-code-says-about-a-week) | Here now, and on the site |
| `questions.json` | Spare questions and chapter challenge questions | Here now. The site asks them in step 2 |
| `headlines.json` | 12 made-up headlines for practice, one at the end of each week | Here now, and on the site |
| [`food-facts/`](food-facts/README.md) | One small fact for each of the 36 food badges, and the 16 questions on the home page | Here now |

The steps are in the [build order](../architecture/build-order.md). The pull request that first needs a file decides its exact format, and can still change the ones that are here.

The lessons, questions and foods are made from the pages in `food-almanac/`. To change a sentence, change it in both places in the same pull request. A test compares them.

## Lessons

One file for each lesson, in a folder for each chapter:

```
sections/
  0-whats-on-the-plate/
  1-what-it-does/
  2-inside-your-body/
  3-what-you-cant-see/
  4-shop-and-cook/
  5-weigh-the-evidence/
```

A lesson's file name is its badge's `id`, such as `0-whats-on-the-plate/grain-foods.json`. [`sections/README.md`](sections/README.md) says what is in a file.

In `chapters.json`, the book uses the opening under `example`, and `closing`. `own` and `closingWithOwnMeals` are [for later](../product/food-almanac.md#later-told-with-your-own-meals). The picture to play with is under `bowl` in the first chapter and under `figure` in the others: what stands there, what can be tapped, and what each tap says. A sentence there only says what a lesson already says, because the sources are with the lessons.

## Questions

The first question about a lesson is in its own file. `questions.json` holds the rest, each with an `id` that never changes, because we save which ones someone has answered.

| List | What it is |
| --- | --- |
| `spare` | 94 questions, two for each lesson, for the next time when someone left a question without the right answer |
| `challenge` | 45 questions, a pool for each chapter. A chapter challenge asks five of them. `section` is the lesson to turn to after a wrong answer. `foods` are the drawings that stand up |

- **`foods` are what a challenge question or its choices name,** in that order, and at most four. Leave one out when it would be the only choice that stands up, because that points at it: under "rice or butter?" there is no butter to draw, so the rice doesn't stand there either.
- **The choices of a challenge question** come in the order the question names them. When it doesn't name all of them, they are in alphabetical order, like everywhere else.

## Checks

`server/Tests/AppTests/ContentTests.swift` reads the lessons, chapters and questions, and stops the build if one of these fails:

- Every lesson has a badge, two spare questions, a source and a checked date.
- The example of a lesson is at most 80 words, and its one sentence at most 10. The text told with the reader's own meal, for later, can run a little longer.
- Every sentence of an example, every question about one, and every spare and challenge question is also in `food-almanac/`.
- Every blank has an example that can fill it.
- The words in `keep` are in both texts, and every word you can tap is in one of them.
- None of the words we never use is in anything a reader sees.
- Every question has its other choices, and none of them is the answer. When code picks them from a meal, `others` is left out.
- Every lesson question has a hint for a wrong answer. Two don't need one: in *Link or cause* all choices are right, and *Hunger has many causes* shows what the reader wrote that day.

Another test checks that `foods.json` says the same as the food table. Nothing compares the answers of the lessons with them yet.
