# Content

What the site teaches, kept as files so that every change can be reviewed. The server reads them when it starts.

## What goes here

| File | What it holds | Comes with |
| --- | --- | --- |
| [`badges/`](badges/README.md) | The drawings and names of the badges | Here now: 83 of 100 |
| `pages/` | Privacy policy, and how we handle health data | `001-foundation` |
| `foods.json` | Every food we recognise, its group, nutrients and other names | `002-log-a-meal` |
| `replies.json` | Every fixed reply, with the emergency and safety messages | `002-log-a-meal` |
| [`sections/`](sections/README.md) | The 47 lessons, each with its question | Here now. `003-badges` shows the first ones |
| `chapters.json` | How each of the six chapters opens and closes | Here now. `004-field-notes` shows them |
| `questions.json` | Two spare questions for each lesson, and the chapter challenge questions | Here now. `003-badges` and `005-reviews` ask them |
| `headlines.json` | Made-up headlines for practice | With the last chapter |

The plan of the feature that first needs a file decides its exact format. For the files that are here already, that plan can still change it.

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
| `spare` | 94 questions, two for each lesson. They come after a wrong answer, so nobody gets the same question twice in a row |
| `challenge` | 45 questions, a pool for each chapter. A chapter challenge asks five of them. `section` is the lesson to turn to after a wrong answer |

Shuffle the choices every time. Many challenge questions can be asked about someone's own meal instead. Never do that with questions 3, 6 and 8 of `2-inside-your-body`, or with any of `5-weigh-the-evidence`.

24 challenge questions have no `others` yet: their wrong choices still have to be written.

## Writing rules

- Short sentences, like a friend who knows the subject.
- Say what a food is and what it does, never whether a meal was right or wrong.
- Never use these words: healthy, unhealthy, good, bad, should, guilty, too much, too little.
- No calories, grams, portions or body weight. Chapters 4 and 5 may name the numbers on labels and in reference values, but never to judge a meal or as someone's own target.
- If there are exceptions, say so. If it isn't certain, write "tends to" or "can".
- Explain a new word in the sentence that brings it in.
- Nobody qualified has reviewed the lessons yet, and most of the papers were only read as abstracts. Before `008-open-to-everyone` the papers are read in full, and a registered dietitian reads every lesson and question.

## Checks

`server/Tests/AppTests/ContentTests.swift` reads the lessons, chapters and questions, and stops the build if one of these fails:

- Every lesson has a badge, two spare questions, a source and a checked date.
- The example of a lesson is at most 80 words, and its one sentence at most 10.
- Every blank has an example that can fill it.
- The words in `keep` are in both texts, and every word you can tap is in one of them.
- None of the words we never use is in anything a reader sees.
- No question has its answer among the other choices.

Once `foods.json` is here, it will also check that the right and wrong answers agree with it.
