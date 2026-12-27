# Lessons

The 47 lessons of the Food Almanac, one file each. A file is named after its badge, in the folder of its chapter.

They are JSON, like `badges.json`, so the server can read them without another library. A text is a list of sentences, so a changed sentence shows up as one changed line.

## What a lesson holds

| Field | What it holds |
| --- | --- |
| `summary` | The one sentence under the title, and under the badge when an entry brings it |
| `example` | The text. Everyone reads this one |
| `own` | `fits` says in words which entries bring this badge, and which one the line in the margin names. The rest is [for later](../../product/food-almanac.md#later-told-with-your-own-meals): the same lesson told with the reader's own meal. `text` has the blanks, and `blanks` an example for each |
| `keep` | Words that have to stay in both texts, whatever else changes |
| `exampleOnlyFor` | People who have mentioned one of these are only asked about the example, and the book doesn't quote their meals there |
| `mats` | What stands on the page while someone reads. Each mat has a `name` and the things it `holds`. The sentence with that `word` in it is the one that belongs to the thing: point at one, and the other lights up. When the text uses other words, they are under `says`. `picture` is a drawing in `web/src/pictures/`, and without one it is a small card. `share` is how wide a mat is next to the others, and `beside` puts it next to the row. Something with `practice` only comes in when things are put back |
| `crowd` | In place of mats, for *Big or small risk*: ten thousand dots, and how many of them stand out |
| `tryIt` | What to do with that crowd, in place of putting things back |
| `rubOff` | The sentence, counted from 0, that lies under green pencil until someone rubs it off. Only in *Colours* |
| `question` | The question that colours in the badge. The book asks `example`. Today asks `own` when it can be about the meal they just wrote. `notes` says how code picks the choices. `pictures` has a drawing for each choice, when all of them have one. When every choice is right, they are in `choices`, and `says` shows after any of them |
| `words` | The words you can tap. Those whose `opens` lists the reader's own entries are for later. `opens` describes what opens. The site shows a word once it has one of these: `says` is an explanation, `table` a small table where `section` is the lesson a row leads to, `leadsTo` one or more other lessons, and `page` an address on another site |
| `margin` | A question in the margin, and when it appears. Three are for later, because they name days the reader wrote on |
| `card` | A small extra text with its own sources. Only *Kinds of studies* has one |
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
