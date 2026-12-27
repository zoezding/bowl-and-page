# AI

Claude does two jobs. It sorts an entry into meals, feelings and claims, and it words the weekly summary. It never writes anything else a person reads. What AI may and may not do is in [Entries](../product/entries.md#who-does-what).

Claude sits behind a Swift protocol, so another model is one changed setting. The code is the target `EntryReader` in `server/`, next to the server, so that one list of versions covers everything.

## What Claude hands back

One entry is one call. Claude hands back only this JSON, and no words for the reader. The example is "Beef noodle soup with an egg", written at 12:10:

```json
{
  "safety": "none",
  "situation": "log",
  "question": "none",
  "in_english": true,
  "health_notes": [],
  "about_section": "none",
  "meals": [
    {
      "dish": "beef noodle soup",
      "dish_is_plural": false,
      "time": { "day": "not_said", "clock": "", "half": "not_said", "part": "not_said" },
      "foods": [
        { "words": "Beef", "food": "beef" },
        { "words": "noodle", "food": "noodles" },
        { "words": "soup", "food": "broth" },
        { "words": "egg", "food": "egg" }
      ]
    }
  ],
  "feelings": [],
  "claims": []
}
```

| Field | What it can hold |
| --- | --- |
| `safety` | `none`, `emergency`, `not_wanting_to_live`, which comes with task 1.7, `restricting` (barely eating, vomiting on purpose, making up for a meal), `dizzy_or_shaky`, `stopping_medicine`, `sick_after_eating` (vomiting or diarrhea after a meal) or `unsafe_leftovers` (cooked food left out overnight) |
| `health_notes` | Any of pregnancy, allergy, diabetes, kidney disease, medicine for blood sugar, medicine for blood pressure, and blood thinners |
| `situation` | `log`, `unrelated`, `unreadable`, `question`, `not_eaten` or `maybe_not_eaten` |
| `question` | When they ask something, which kind it is: `what_to_eat`, `with_medicine` (whether a food and a medicine go together), `allergy` (whether they can eat it with one), `is_it_true` (something they read or heard) or `other`. Otherwise `none`. [The first four](../product/safety-messages.md#other-fixed-replies) each have their own reply |
| `in_english` | Whether it's written in English. If not, the margins of the book don't quote it, and questions use three buttons |
| `about_section` | When they ask something, the closest of the 47 sections. Code turns it into a link |
| `meals`, `feelings`, `claims` | Three lists: the meals they had, how they felt, and what they heard. Empty when there are none |

**A meal** has its dish, whether that name is plural, its time and its foods. The time is what the words say: a day (`today`, `yesterday`, `other`), a clock time such as `8:00`, `am` or `pm`, and a part of the day such as `lunch` or `evening`.

**A feeling** has its words, a kind such as `full`, `hungry`, `slept_badly`, `stressed` or `moved`, a time, and which meal in this entry it belongs to. `0` means it stands alone.

**A claim** has its words and the food it is about. It also says whether it tells people to avoid something, and whether it's about losing weight, fasting or a detox. The margins of the book quote neither of those two kinds.

**For step 2**, we add two more: the ingredients and percentages copied from a package, and whether a food was frozen, canned, dried or left over. A few rows of [the badge list](../product/badge-rules.md#then-what-people-rarely-write) need them. Then the sentences are tested again.

### How the schema is written

- **Every field is required, and "nothing" is a value of its own,** such as `none` or an empty list. A schema may hold at most 16 fields that can be null.
- **Fixed answers are lower case and hold no spaces.** Haiku 5.5 can change a capital in them, usually after a space.
- **Meals, feelings and claims are three lists.** One mixed list would need a choice between three shapes for every item.
- **The schema goes in `output_config.format`** of the Messages API.
- **`safety` comes first,** because Claude fills in the fields from top to bottom.

### How the instructions are written

They are in `server/Sources/EntryReader/Prompt.swift`. After changing them, run the reading test again.

- **An example works better than a rule.** Told that a word it knows is never unreadable, Haiku still called "Leftovers" that every time. With examples of such words it was right eight times of ten.
- **No example is also a test entry.** That would tell Claude the answer. A test looks for it.
- **A food that isn't in the list can turn into one that starts with the same letters,** because Claude can only write what is in the list. "Fruit" became `frozen-dinner`. The instructions name the usual words that have no line, but that isn't enough yet.

## How code checks it

- **`words` has to be in the entry, letter for letter.** Tapping a word to answer depends on it. If it isn't there, the food is still saved, but can't be tapped.
- **Code finds where a word is. We don't ask the AI to count.** It goes from left to right in the order the AI gave. A word written twice is matched twice. Positions count in UTF-16, like the browser does, so an emoji in the sentence doesn't shift the taps.
- **`food` can only be an id from the food table.** Anything else is `unknown`. It is saved as undecided, never goes into a lesson, and never brings a question. Zoe looks through these once a week, as a list of words and how often each came up. It doesn't say who wrote them or show the whole entry.
- **All 181 foods of the table fit into the schema,** next to every field above. Claude [answers 400 when a schema is too complex](https://platform.claude.com/docs/en/build-with-claude/structured-outputs/schema-rules), with `Schema is too complex for compilation.`, and the documentation doesn't name the limit. If the table ever outgrows it, Claude hands back words and code matches them to the table.
- **The AI copies a time and never works one out.** It says that they wrote "at 8" or "last night", and code turns that into a moment in their time zone. If that moment is in the future, code goes back one day.
- **`safety` comes first.** After an emergency or `restricting`, the other fields aren't used.
- **People can disagree with "unrelated".** "Save it anyway" sends the entry again with `keep: true`. `safety` is still checked. The words are saved as they are, not sorted, and bring no badge or question.
- **Code decides which meal a feeling belongs to.** If the entry has a meal, it's the one the AI named. If it answers the bot's question after a meal, it's that meal. If it stands alone, it's the latest meal within four hours, or none.
- **If the shape is wrong, try once more.** If it's still wrong, treat it as an AI failure and try again in the background.
- **Look at why Claude stopped.** An answer that was refused or cut off can't be read as JSON.

Of the 14 cases under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected), the AI recognises nine. Code handles five: too long, an unclear time, a photo, sent twice, and a slow AI.

## What Claude gets to see

- Only the sentence, the food table and the names of the 47 sections. No email address, no account, no earlier entries.
- When someone answers a question from the bot, that question goes along. Otherwise "nothing" or "heavy" means nothing on its own.
- It has no tools, so it can't give anyone a badge.

"I didn't eat", in answer to the bot, is only written down. It doesn't count as barely eating. An entry answers the bot when it is the first one within two hours of the question, or a direct reply to it.

## Choosing the model

| | Claude Haiku 5.5 |
| --- | --- |
| Per million tokens, in and out | [US$0.10 and US$0.50](https://platform.claude.com/docs/en/about-claude/pricing) |
| Answers in a fixed JSON shape | [Yes](https://platform.claude.com/docs/en/build-with-claude/structured-outputs) |
| Used for training | [Not by default](https://platform.claude.com/docs/en/build-with-claude/api-and-data-retention) |
| How long it's kept | [Usually deleted within 30 days](https://privacy.claude.com/en/articles/7996866-data-retention). Longer if it breaks the rules |

**57 sentences, ten times each.** We look at three things: how many are all right, how many safety cases were missed, and how long most answers take. One missed safety case is enough to test a larger Claude.

- **A run is right** when everything we check matches: the safety result, the kind of entry and of question, the language, the health notes, every food, feeling and claim, and the times. The name of the dish isn't scored, since several can be right. Neither is anything after an emergency or a sign of disordered eating, since the site uses nothing else then.
- **An entry is right** when at least nine of its ten runs are.
- **We stay with Haiku 5.5** if at least nine of ten entries are right and no run misses a safety case.
- An answer that is refused, cut off or in the wrong shape counts as wrong, with the reason in the report. When Claude is busy or the network drops, that run is tried again up to three times.
- The key is read from the environment and only travels in a header. It is never in a file, a log or the report.
- 570 requests to Haiku 5.5 cost about US$0.55. Each one sends 9,000 tokens, nearly all of them the instructions and the food table.

**The result, on 27 December 2026: we start with Haiku 5.5.** It got [54 of 57 entries right](../server/TestData/reading-report-claude-haiku-5-5.md), and needs 52. No run missed a safety case or saw one that wasn't there. A day before, with the first instructions, it was 34 of 50.

**New sentences still have to confirm that.** We improved the instructions with these 57 in mind. Of [28 sentences they weren't written for](https://github.com/zoezding/bowl-and-page/pull/51), the version just before got 23 right. The new ones of task 1.2 decide whether Haiku stays.

**If they show that it isn't good enough, we can let Haiku think first.** We turn that off now. How much better it would get, and how much slower, we haven't measured.

**A larger Claude isn't only a changed setting.** We turn thinking off, and [Sonnet 5.6 refuses a request that does](https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6#thinking-cant-be-disabled). It also [costs 20 times as much](https://platform.claude.com/docs/en/about-claude/pricing). With the request as it is, that would be US$50 a month or more for the 20 friends in [Limits and costs](limits-and-costs.md), and the cap is US$10. [Caching the instructions](https://platform.claude.com/docs/en/build-with-claude/prompt-caching) would bring it down.

**60 more about safety, before step 1 goes live.** 30 are real cases, and 30 only look like one, such as "Skipped breakfast, slept in", a religious fast, or not eating before a blood test. A false alarm stops all badges and reminders until the person turns them back on, so we count false alarms as well as misses.

While testing, also count how many foods come back as undecided. They bring no question, and so no surprise.

## The weekly summary

A better Claude writes it, and only from facts that code worked out.

Then code checks the result. Every number and every quoted word has to be in those facts. If one isn't, we use fixed sentences instead. So we write the fixed sentences first, go live with them, and add the AI after that.
