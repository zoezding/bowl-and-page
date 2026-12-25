# Content

What the site teaches, kept as files so that every change can be reviewed. The server reads them when it starts.

## What goes here

| File | What it holds | Comes with |
| --- | --- | --- |
| [`badges/`](badges/README.md) | The drawings and names of the badges | Here now: 83 of 100 |
| `pages/` | Privacy policy, and how we handle health data | `001-foundation` |
| `table.json` | The foods on the home page, each with one small fact | `001-foundation` |
| `emergency.json` | The emergency reply, the phrases that bring it up, and examples to test them | `001-foundation` |
| `foods.json` | Every food we recognise, its group, nutrients and other names | `002-log-a-meal` |
| `replies.json` | Every other fixed reply, with the safety messages | `002-log-a-meal` |
| `sections/` | The 47 lessons | `003-badges` brings the first ones |
| `questions.json` | Review and page challenge questions | `005-reviews` |
| `headlines.json` | Made-up headlines for practice | With the last chapter |

The plan of the feature that first needs a file decides its exact format.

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

A lesson's file name is its badge's `id`, such as `0-whats-on-the-plate/grain-foods`. Each lesson has one sentence that sums it up, the example text, the text that takes your own meal, its fill-in question, the meals that can bring it up, its sources, and the date they were checked.

## Checks

A test will read every file and stop the build if one of these fails:

- Every lesson has a badge, two review questions, a source and a checked date.
- A lesson is at most 80 words, and its one sentence at most 10.
- Every blank has an example that can fill it.
- The right and wrong answers of a question agree with `foods.json`.
