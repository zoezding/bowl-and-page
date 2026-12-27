# Food facts

You get a food badge the first time you write that food, and one small fact comes with it. There are 36 badges, with one sentence each, in [`food-facts.json`](food-facts.json).

| Field | What it holds |
| --- | --- |
| `id`, `name` | The food badge, as in [`badges.json`](../badges/README.md) |
| `fact` | The sentence |
| `question` | The question on the small card under that food on the home page. Its answer is `fact`. `null` for the 20 foods that aren’t on the table |
| `source` | Where the fact comes from. `null` if we haven’t found a source yet |
| `checked` | The day someone opened the source and compared it with the fact. `null` if nobody has |

The home page has 16 foods on a computer and 10 on a phone. If a fact changes, its question has to change with it.

## Writing rules

- At most 15 English words, about something surprising.
- Only where a food comes from, how it’s made, or what it’s related to. Nothing about whether it’s good for you, and nothing about nutrition. That is what knowledge badges are for.
- Cake and chips are written the same way as vegetables.
- Written beforehand. AI doesn’t change them.

## How sure we are

Each of the 36 was compared with its source.

- Chocolate is the weakest match. Its source calls roasting the most important step, and says that fermenting makes what the flavour comes from.
- Bread’s source says that gas bubbles fill the dough. That they are the holes is our own step.
- Tofu is about the firm kind. Silken tofu isn’t pressed.
- Garlic’s source also counts bruising and chewing.
- A dietitian reads them for v1, together with the lessons.
