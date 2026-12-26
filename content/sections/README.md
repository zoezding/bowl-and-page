# Lessons

The 47 lessons of the Food Almanac, one file each. A file is named after its badge, in the folder of its chapter.

They are JSON, like `badges.json`, so the server can read them without another library. A text is a list of sentences: a changed sentence shows up as one changed line, and an uncut section can show only its first sentence.

## What a lesson holds

| Field | What it holds |
| --- | --- |
| `summary` | The one sentence that shows before the lesson is opened |
| `example` | The text everyone can read |
| `own` | The same lesson, told with the reader's own meal. `text` has the blanks, `blanks` an example for each, and `fits` says in words which meals can fill them. A lesson without `own` always shows the example |
| `keep` | Words that have to stay in both texts, whatever else changes |
| `exampleOnlyFor` | People who have mentioned one of these always read the example |
| `question` | The question that colours in the badge: `example`, and `own` when it can be asked about their own meal. `notes` says how code picks the choices |
| `words` | The words you can tap. `opens` describes what opens, `says` is the text itself |
| `margin` | A question in the margin, and when it appears |
| `card` | A small extra text. Only *Kinds of studies* has one |
| `animation` | The words of the moving picture after a right answer. `lines` are in order, `when` says what brings a line up, and `drawn` is the writing in the picture |
| `sources` | Where the facts come from |
| `checked` | The day the facts were last compared with the sources |

`fits`, `when`, `notes` and `opens` are for the people who write the code. Readers never see them.

## Blanks

`{meal}` is a blank. Code fills it, never AI, and changes nothing else except a word between singular and plural, or its article.

- `____` is the gap in a question.
- `{choice}` is the wrong answer someone picked. What follows it, such as `{group}`, depends on that food.
- An `own` question without `others` takes its other choices from the same meal. Unless its `notes` say otherwise, the right answer is a food with a lot of what the question asks about, and the others have none of it.
- `exampleOnlyFor` names the health notes that reading an entry can bring: `pregnancy`, `diabetes`, `kidney_disease`, `blood_sugar_medicine`, `blood_pressure_medicine`, `blood_thinner`.

## Still to write

- **Hints for 13 questions about their own meal:** `protein`, `fats`, `the-route`, `glycemic-index`, `iron`, `vitamin-c-helps-iron`, `bones`, `sodium-and-potassium`, `colours`, `small-but-needed`, `front-of-package-claims`, `food-safety` and `supplements`. The hint of their example doesn't fit.
- **The other choices** of the `own` question in `food-safety`, and all three choices in `link-or-cause`.
- **The `own` question** of `big-or-small-risk`. It asks which number is missing from the week's headline.
- **The table of headline words** that *linked to* opens in `link-or-cause`.
- **A source for the card** in `kinds-of-studies`.
