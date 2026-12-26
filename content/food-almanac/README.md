# Food Almanac

The Food Almanac is a textbook written with your own meals. Its six chapters are the six levels, with 47 sections in all. One section teaches one thing, and matches one of the 47 knowledge badges.

These pages hold the text as it was written, with the reasons behind it. They are for people who write, review and build the book. The files the server reads come later, in `content/sections/` and `content/questions.json`, and are made from these.

| Page | What it holds | Sections |
| --- | --- | --- |
| [Level 0](0-whats-on-the-plate.md) | What’s on the plate | 7 |
| [Level 1](1-what-it-does.md) | What it does | 8 |
| [Level 2](2-inside-your-body.md) | Inside your body | 8 |
| [Level 3](3-what-you-cant-see.md) | What you can’t see | 8 |
| [Level 4](4-shop-and-cook.md) | Shop and cook | 8 |
| [Level 5](5-weigh-the-evidence.md) | Weigh the evidence | 8 |
| [Spare questions](spare-questions.md) | 94 questions for after a wrong answer, and which one comes when | |
| [Food table](foods.md) | The group and nutrients of 181 foods. Where a chapter differs, the table is right | |
| [What each blank takes](blanks.md) | Which of their meals can be dragged into which blank | 22 so far |

All six chapters are settled. A dietitian hasn’t reviewed them yet.

## The three parts of the book

Badges and lessons are in one book, and the navigation has a single tab for it, Almanac.

| Part | It shows | What is on it |
| --- | --- | --- |
| Cover | What I collected | Every coloured badge is a sticker you can pick up and throw. Tap one, and the page beside it says which meal found it. Tap again to turn to its section, or to the back for a food |
| Six chapters | What I learned | A chapter opens with its badges, which are its contents. The ones you haven’t found are empty places. Beside them are the opening text, a picture to play with and the challenge. Tap a badge to turn to its section |
| Foods, A to Z, at the back | What I ate | 36 foods in alphabetical order. Tap one for its small fact, the days you ate it, the sections it leads to, and how many you haven’t found. It only says how many, not which |

- Almanac opens on the cover. Someone without a single sticker starts at the opening of the first chapter.
- A badge that is still a pencil outline isn’t on the cover. One line beside the cover mentions it, and tapping it goes to the question.
- A hidden badge has no empty place. It appears on the cover once you have it, and opening it says what it was for.
- The more stickers there are, the smaller they get. There is room for 100.
- On a phone, the back first lists only the foods you wrote. One tap opens the rest.

## What a section looks like

A section is a short text with words to tap, one blank, a margin and a picture.

| Part | What it needs |
| --- | --- |
| Title | The same as the badge |
| One line | What shows before the section is unfolded. At most 10 words |
| Text | At most 80 words, in two versions: with an example, and with your own meals |
| Words to tap | They open a list of the entries behind them |
| Blank | One question, answered from the person’s own diary where possible |
| Margin | The day it was added, the person’s own words, and what they wrote there |
| Picture | The badge of this section, already drawn. After a right answer it becomes a moving picture to play with |
| Animation | Only after a right answer. Its words are at the end of each section in the order they appear, and a dietitian reads them with the text. If they change here, they change in the design too |
| Sources | Every fact has one, and a tap shows it |

Each chapter also has an opening text, a picture to play with, and a closing line.

## How a section grows

| What happened | Text | Picture and badge |
| --- | --- | --- |
| Not found yet | The title, the one line, and a “Read with an example” button | An empty place |
| They read the example and reached the question | The example | A pencil outline |
| They wrote a meal that fits | Told with their own meal, with the date in the margin | A pencil outline |
| They filled in the blank right | No change | Coloured in and stamped with the date. Then it acts by itself, and the cover has one more sticker |

The example can be read from the first day, and someone who doesn’t eat a certain food can still read the whole book. Signed out, people can read 35 sections and answer their questions. The other 12 only show their title, one line and first sentence, and signing in cuts them open. The product spec lists those 12.

## How the text and the diary connect

- **Tap a word to see entries.** An underlined word opens the meals behind it, the latest first, at most five.
- **Tell it again with another meal.** When more than one meal fits, the margin holds the most recent ones, at most three. Drag one into the text and it takes the blank’s place. A tap does the same.
- **Quoting.** Only quote what someone wrote, without changing a letter.
- **Questions in the margin.** Only after the same thing happened three times or more. Ask what they noticed, never what they should do.
- **Writing in the margin.** People can write there at any time. AI doesn’t change it or comment.

## Which meal goes into the text

Code chooses. AI has no part in it.

1. Find the meals that can fill every blank of the section. Each section says what it needs.
2. If several can, take the one written most completely, then the most recent.
3. Once chosen, it stays, unless the person changes it. Otherwise it would be different on every visit.
4. If that meal is deleted or changed, use another one. If none fits, go back to the example.
5. A meal from a day with a feeling that belongs to Safety in the product spec never goes into the text.

## Writing rules

- Short sentences in English, like a friend who knows the subject.
- Say what a food is and what it does. Don’t say whether a meal was good.
- Don’t use these words: healthy, unhealthy, good, bad, should, guilty, too much, too little.
- No calories, grams, amounts or weight. The exception is Level 4 and Level 5, where numbers may appear to explain labels and recommended amounts. They never judge someone’s meals, and are never a personal goal.
- If there are exceptions, say so. When unsure, use “tends to” or “can”.
- Explain a new term in the sentence where it first appears.
- Write a blank as `{…}`. Code only fills blanks and adjusts plurals and articles. It changes nothing else.
- A registered dietitian reads every section before it goes live.

## Still open

These changes are suggested in the original and not accepted yet. The pages here keep the current wording.

| Where | Now | Suggested |
| --- | --- | --- |
| Writing rules, dietitian | Before it goes live | Before v1 opens to everyone. The product spec already says this |
| Level 0, section 1, blank | The vegetable is the ____ | The one that shares a group with potatoes is the ____. The word “vegetable” gives the answer away |
| Level 0, section 2, blank | The grain food is the ____ | The part that started out in a field of grain is the ____ |
| Level 0, section 3, blank | The protein food is the ____ | The one that shares a group with yogurt is the ____ |
| Level 0, section 4, blank | The spread is the ____ | The Food Guide plate has no section for the ____ |
| Level 1, opening and section 1; Level 3, section 3 | “eight notes”, “its own note”, “the next note” | “pages” and “page”, now that the book isn’t called Field Notes |
| Level 5, section 7 | Reading to the end and pressing Check in brings the outline | Reaching the question brings it. The button is gone from the design |

The opening pictures of Levels 2 to 5 have sketches that aren’t here. Their rules are, under “Opening picture” in each chapter.
