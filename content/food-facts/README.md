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

## Before they go live

- The 16 on the home page are checked. The other 20 aren’t: only the quote in the search results was read. Open each one, compare it, and fill in `checked`.
- Juice and Olive oil have no source yet. Don’t use them until they do.
- Chocolate is the weakest match of the 16. Its source calls roasting the most important step, and says that fermenting makes what the flavour comes from.
- Bread’s source says that gas bubbles fill the dough. That they are the holes is our own step.
- The sources for Tofu, and for Yogurt and cheese, are Wikipedia. Find better ones.
- The badge is called Chilli, and the lessons write chili. Choose one.
- A dietitian reads them for v1, together with the lessons.
