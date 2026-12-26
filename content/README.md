# Content

What the site teaches, kept as files so that every change can be reviewed. The server reads them when it starts.

## What goes here

| File | What it holds | Comes with |
| --- | --- | --- |
| [`badges/`](badges/README.md) | The drawings and names of the badges | Here now: all 100 |
| `pages/` | Privacy policy, and how we handle health data | `001-foundation` |
| `table.json` | The foods on the home page: `id`, name and picture | `001-foundation` |
| `emergency.json` | The emergency reply, the phrases that bring it up, and examples to test them | `001-foundation` |
| `foods.json` | Every food we recognise, its group, nutrients and other names | `002-log-a-meal` |
| `replies.json` | Every other fixed reply, with the safety messages | `002-log-a-meal` |
| [`sections/`](sections/README.md) | The 47 lessons, each with its first question | Here now. `003-badges` shows the first ones |
| `chapters.json` | How each of the six chapters opens and closes | Here now. `004-field-notes` shows them |
| [`food-almanac/`](food-almanac/README.md) | The text of the book as it was written: six chapters, 94 spare questions, the food table and the writing rules | Here now |
| `questions.json` | Spare questions and chapter challenge questions | Here now. `003-badges` and `005-reviews` ask them |
| `headlines.json` | Made-up headlines for practice | With the last chapter |

The plan of the feature that first needs a file decides its exact format. For the files that are here already, that plan can still change it.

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

A lesson's file name is its badge's `id`, such as `0-whats-on-the-plate/grain-foods.json`. [`sections/README.md`](sections/README.md) says what is in a file and what still has to be written.

In `chapters.json`, `closingWithFewMeals` is the end of the book for someone whose own meals fill less than half of it.

## Questions

The first question about a lesson is in its own file. `questions.json` holds the rest, each with an `id` that never changes, because we save which ones someone has answered.

| List | What it is |
| --- | --- |
| `spare` | 94 questions, two for each lesson, for after a wrong answer |
| `challenge` | 45 questions, a pool for each chapter. A chapter challenge asks five of them. `section` is the lesson to turn to after a wrong answer |

24 challenge questions have no `others` yet: their wrong choices still have to be written.

## Checks

`server/Tests/AppTests/ContentTests.swift` reads the lessons, chapters and questions, and stops the build if one of these fails:

- Every lesson has a badge, two spare questions, a source and a checked date.
- The example of a lesson is at most 80 words, and its one sentence at most 10.
- Every sentence of an example, and every spare question, is also in `food-almanac/`.
- Every blank has an example that can fill it.
- The words in `keep` are in both texts, and every word you can tap is in one of them.
- None of the words we never use is in anything a reader sees.
- No question has its answer among the other choices.

Once `foods.json` is here, it will also check that the right and wrong answers agree with it.
