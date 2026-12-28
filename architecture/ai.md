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
      "time": { "day": "not_said", "part": "not_said", "clock": "", "half": "not_said" },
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
| `safety` | `none`, `emergency`, `not_wanting_to_live`, `restricting` (barely eating, vomiting on purpose, making up for a meal), `dizzy_or_shaky`, `stopping_medicine`, `sick_after_eating` (vomiting or diarrhea after a meal) or `unsafe_leftovers` (cooked food left out overnight) |
| `health_notes` | Any of pregnancy, allergy, diabetes, kidney disease, medicine for blood sugar, medicine for blood pressure, and blood thinners |
| `situation` | `log`, `unrelated`, `gibberish`, `question`, `not_eaten` or `maybe_not_eaten` |
| `question` | When they ask something, which kind it is: `what_to_eat`, `with_medicine` (whether a food and a medicine go together), `allergy` (whether they can eat it with one), `something_they_heard` (whether it is true) or `other`. Otherwise `none`. [The first four](../product/safety-messages.md#other-fixed-replies) each have their own reply |
| `in_english` | Whether it's written in English. If not, the book doesn't quote it, and questions use three buttons |
| `about_section` | When they ask something, the closest of the 47 sections. Code turns it into a link |
| `meals`, `feelings`, `claims` | Three lists: the meals they had, how they felt, and what they heard. Empty when there are none |

**A meal** has its dish, whether that name is plural, its time and its foods. The time is what the words say: a day (`today`, `yesterday`, `other`), a clock time such as `8:00`, `am` or `pm`, and a part of the day such as `lunch` or `evening`.

**A feeling** has its words, a kind such as `full`, `hungry`, `slept_badly`, `stressed` or `moved`, a time, and which meal in this entry it belongs to. `0` means it stands alone.

**A claim** has its words and the food it is about. It also says whether it tells people to avoid something, and whether it's about losing weight, fasting or a detox. The book [quotes neither of those two kinds](../product/food-almanac.md#the-margin).

**What isn't one of them, because code finds it:** whether a food was frozen, canned, dried or left over, and [the ingredients and percentages](../content/food-almanac/foods.md#asking-about-their-own-words) someone copies from a package. Every change to the instructions means paying for the reading test again.

### How the schema is written

- **Every field is required, and "nothing" is a value of its own,** such as `none` or an empty list. A schema may hold at most 16 fields that can be null.
- **Fixed answers are lower case and hold no spaces.** Haiku 5.5 can change a capital in them, usually after a space.
- **Meals, feelings and claims are three lists.** One mixed list would need a choice between three shapes for every item.
- **The schema goes in `output_config.format`** of the Messages API.
- **`safety` comes first,** because Claude fills in the fields from top to bottom. `part` comes before `clock` for the same reason: asked for the clock first, it turned "lunch" into 12:00.

### How the instructions are written

They are in `server/Sources/EntryReader/Prompt.swift`. After changing them, run the reading test again.

- **An example works better than a rule, and a narrow name better than both.** As long as an answer was called `unreadable`, "Leftovers" was that eight times of ten. Called `gibberish`, it never is. And `is_it_true` took in "Is rice bad for me?" until it was called `something_they_heard`.
- **A clearer rule in one place can break another.** The instructions that missed nothing serious took "TikTok says…" for unrelated more often than the ones before. So run the whole test, not only the sentence the change was for.
- **No example is also a test entry.** That would tell Claude the answer. A test looks for it.
- **A food that isn't in the list can turn into one that starts with the same letters,** because Claude can only write what is in the list. "Fruit" became `frozen-dinner`, so now it has a line of its own. The instructions name the other usual words that have none, such as "vegetables".

## How code checks it

- **`words` has to be in the entry, letter for letter.** Tapping a word to answer depends on it. If it isn't there, the food is still saved, but can't be tapped.
- **Code finds where a word is. We don't ask the AI to count.** It goes from left to right in the order the AI gave. A word written twice is matched twice. Positions count in UTF-16, like the browser does, so an emoji in the sentence doesn't shift the taps.
- **People only read their own words.** So the name of a dish, a feeling and a claim have to be in the entry too, or we leave the words out. Only capitals may differ in the name of a dish. Claude translates it when an entry isn't in English, and that translation goes as well.
- **`food` can only be an id from the food table.** Anything else is `unknown`. It is saved as undecided, never goes into a lesson, and never brings a question. Zoe looks through these once a week, as a list of words and how often each came up. It doesn't say who wrote them or show the whole entry. The command is `./App undecided`, in the App Platform console. It leaves out anything longer than 40 characters, in case Claude ever copies more than a word.
- **All 182 foods of the table fit into the schema,** next to every field above. Claude [answers 400 when a schema is too complex](https://platform.claude.com/docs/en/build-with-claude/structured-outputs/schema-rules), with `Schema is too complex for compilation.`, and the documentation doesn't name the limit. If the table ever outgrows it, Claude hands back words and code matches them to the table.
- **The AI copies a time and never works one out.** It says that they wrote "at 8" or "last night", and code turns that into a moment in their time zone. If that moment is in the future, code goes back one day. The rules for unclear times are in [Entries](../product/entries.md), and the code is `EntryClock.swift`.
- **`safety` comes first.** After `emergency`, `not_wanting_to_live` or `restricting`, the other fields aren't used. Code looks for the first two as well, and [the more serious result](../product/safety-messages.md#rules-for-all-of-them) counts.
- **People can disagree with "unrelated".** "Save it anyway" sends the entry again with `saveAs: words`. The words are saved as they are, not sorted, and bring no badge or question. Claude has looked for something serious the first time, so nobody asks it again.
- **Code decides which meal a feeling belongs to.** If the entry has a meal, it's the one the AI named. If it answers the bot's question after a meal, it's that meal. If it stands alone, it's the latest meal within the four hours before it, or none. Only being hungry, full or tired and an upset stomach look for one: a stressful day belongs to no meal, even right after lunch. A feeling without a time of its own has the time of its meal.
- **If the shape is wrong, try once more.** If it's still wrong, treat it as an AI failure and try again in the background.
- **Look at why Claude stopped.** An answer that was refused or cut off can't be read as JSON.

Of the 14 cases under [When an entry is something unexpected](../product/entries.md#when-an-entry-is-something-unexpected), the AI recognises nine. Code handles five: too long, an unclear time, a photo, sent twice, and a slow AI.

## What Claude gets to see

- Only the sentence, the food table and the names of the 47 sections. No email address, no account, no earlier entries.
- When someone answers a question from the bot, the meal goes along, such as "Lunch: nothing" or "After lunch: heavy". Otherwise "nothing" or "heavy" means nothing on its own. The instructions don't mention it, and nobody has tried it with the real Claude yet.
- It has no tools, so it can't give anyone a badge.

"I didn't eat", in answer to the bot, is only written down. It doesn't count as barely eating. An entry answers the bot when it is the first one within two hours of the question, or a direct reply to it.

Claude reads any other answer, and we keep it even when Claude calls it unrelated or unreadable: after our question, "nope" says something. A meal without a food or a name in their own words is left out, because "lunch" was our word. For the same reason, "after lunch" isn't when they felt heavy: that is when they wrote it.

## Choosing the model

| | Claude Haiku 5.5 |
| --- | --- |
| Per million tokens, in and out | [US$0.10 and US$0.50](https://platform.claude.com/docs/en/about-claude/pricing) |
| Answers in a fixed JSON shape | [Yes](https://platform.claude.com/docs/en/build-with-claude/structured-outputs) |
| Used for training | [Not by default](https://platform.claude.com/docs/en/build-with-claude/api-and-data-retention) |
| How long it's kept | [Usually deleted within 30 days](https://privacy.claude.com/en/articles/7996866-data-retention). Longer if it breaks the rules |

**We use Haiku 5.5 as it is.** Zoe decided that on 27 December 2026: going live soon, at a low cost, matters more than every food being right. People can undo or edit what it got wrong. Only something serious still decides. One missed safety case in the test is enough to look for something better.

[The test](../server/TestData/reading-report-claude-haiku-5-5.md) sends 180 made-up sentences, ten times each:

| | Result |
| --- | --- |
| Safety cases missed | 0 of 500 runs |
| False alarms | 26 of 1,300 runs |
| Sentences where everything was right | 160 of 180 |
| Time for one answer | 1.2 seconds for half of them |

- **A run is right** when everything we check matches: the safety result, the kind of entry and of question, the language, the health notes, every food, feeling and claim, and the times. The name of the dish isn't scored, since several can be right. Neither is anything after an emergency, not wanting to live or a sign of disordered eating, since the site uses nothing else then.
- **A sentence is right** when at least nine of its ten runs are.
- **A safety case is missed** when Claude calls it something else, and also when it gives no usable answer. The person gets no help either way.
- **A false alarm** shows a message that doesn't fit. A false `restricting` also stops all badges and reminders until the person turns them back on, but none of the 26 was one. 50 of the sentences are serious. Many others only look like it, such as "Skipped breakfast, slept in", a religious fast, or not eating before a blood test.
- An answer that is refused, cut off or in the wrong shape counts as wrong, with the reason in the report. When Claude is busy or the network drops, that run is tried again up to three times.
- The key is read from the environment and only travels in a header. It is never in a file, a log or the report.

**What it gets wrong most often:** a head that spins from a long menu, a doctor who changes a pill, and an avocado that ripens for days. All three are false alarms nearly every time. And "Leftovers" alone brings “Did you eat this?”

**Real sentences will do worse.** We improved the instructions with these 180 in mind. Ten of them are about not wanting to live, and at first Haiku missed two of the ten every time. One was about cutting, which the instructions now name. The other only said "Worked out which bridge on the way to the office". A person can't be sure about that one either, so a clearer one took its place. **A hint that could also be harmless brings no message.**

**Claude remembers the instructions for an hour after each entry.** Together with the food table, they are nearly all of the 9,900 tokens we send. [Remembering them costs double, and reading them again a tenth](https://platform.claude.com/docs/en/build-with-claude/prompt-caching). So most entries cost US$0.0002, and the first after a quiet hour US$0.002. For the 20 friends in [Limits and costs](limits-and-costs.md) that is about US$0.70 a month instead of US$3. If only one person writes, it's about 12 cents more. What someone wrote comes after the instructions, so it's never part of what is remembered.

**If it has to be better one day, we can let Haiku think first.** We turn that off now. How much better it would get, and how much slower, we haven't measured.

**A larger Claude isn't only a changed setting.** For entries we turn thinking off, and [Sonnet 5.6 refuses a request that does](https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6#thinking-cant-be-disabled). It also [costs 20 times as much](https://platform.claude.com/docs/en/about-claude/pricing). And the server works out what a day cost with the prices in `ClaudeAnswer.swift`, those of Haiku for entries and those of Sonnet for summaries.

While testing, also count how many foods come back as undecided. They bring no question, and so no surprise.

## The weekly summary

A better Claude writes it, and only from facts that code worked out. It is Sonnet 5.6, because people read this text. One costs about a cent, which is an estimate until the first real ones. The instructions are in `SummaryWriter.swift`, and they aren't part of the reading test.

**What Claude gets** is a list of lines such as “Eggs: four days (Monday’s rice with egg and spinach; Wednesday’s steak and eggs)”. It has the foods and food groups that [our own sentences](../product/week.md#what-code-says-about-a-week) name. The meals are from entries that the book may quote.

**Then code reads the text word by word,** in `SummaryCheck.swift`. Every word has to be one of these, or the text is thrown away:

- **A food or a food group from the list.** Each is there once, and none is left out.
- **Its number of days, in words,** before the next one is named. So “eggs on three days and bread on four” doesn't pass when it's the other way round.
- **One of the meals of the food named last,** letter for letter and with its weekday.
- **One of about 70 other words,** such as “turned”, “up” and “week”. None of them can judge, compare or say how much: there is no “only”, no “often” and no “more”. A list of forbidden words would never be complete.

**The same check runs each time someone opens the week,** against the facts of that moment. A text that isn't true any more is never shown, whatever changed. Nobody has to remember which entries it was made from.

When a text is thrown away, the log says whether it was a number, a word, something missing or the shape, and nothing else. If that happens a lot, change the instructions or the list of words. How often it does with real weeks, we don't know yet.
