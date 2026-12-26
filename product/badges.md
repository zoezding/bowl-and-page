# Badges

All badges live in one book, the Food Almanac. There is no separate page for badges. A knowledge badge is the picture of its section in one of the six chapters. A food badge is at the back, in Foods, A to Z. A hidden badge only appears on the cover. The six chapters are the six levels, and no chapter is locked. When you are signed out, two sections in each chapter need a sign-in. The drawings of all 100 are in [`content/badges/`](../content/badges/README.md).

| Kind | How many | How you get it | Is there a question? |
| --- | --- | --- | --- |
| Knowledge badge | 47 | Something you write finds it: a meal, a feeling or a claim you heard. Then you answer one question right | Yes |
| Food badge | 36 | The first time you write that food | No. It comes with one small fact |
| Hidden badge | 17 | You do a certain thing. Nobody tells you beforehand | No |

## The six chapters of knowledge badges

| Level | Chapter | What it teaches | What you can do once you have them all | Badges |
| --- | --- | --- | --- | --- |
| 0 | What’s on the plate | Food groups | Look at a bowl of noodles and name the groups in it | 7 |
| 1 | What it does | Carbohydrate, protein, fat, fibre, water | Say what a food mainly gives your body | 8 |
| 2 | Inside your body | Digestion, fullness, blood glucose | Use your own diary to explain one time you got hungry again soon | 8 |
| 3 | What you can’t see | Vitamins and minerals | Say where the iron or calcium in a meal comes from | 8 |
| 4 | Shop and cook | Labels, processing, food safety | Read a food label, and see through the words on the front | 8 |
| 5 | Weigh the evidence | How studies work, supplements, how people differ | Judge whether a piece of nutrition news can be trusted | 8 |

## The 47 knowledge badges

| Level | Badges |
| --- | --- |
| 0 | Vegetables and fruits; Grain foods; Protein foods; Oils, sauces and spreads; Drinks count; Taking a dish apart; The plate picture |
| 1 | Carbohydrates; Whole and refined grains; Fibre; Protein; Plant proteins; Fats; Kinds of fat; Water |
| 2 | The route; What keeps you full; Hunger has many causes; Carbs become glucose; Insulin; Glycemic index; Eating foods together; Moving after a meal |
| 3 | Two kinds of vitamins; Energy helpers; Iron; Vitamin C helps iron; Bones; Sodium and potassium; Colours; Small but needed |
| 4 | Serving size; % Daily Value; Ingredient order; Sugar’s other names; The “High in” symbol; Front-of-package claims; Processing; Food safety |
| 5 | Link or cause; Kinds of studies; Who was studied; Big or small risk; Patterns over superfoods; Supplements; Recommended amounts; Needs change |

What each one teaches and how it is asked is in the lessons, under `content/`.

## The 36 food badges

| Group | How many | Badges |
| --- | --- | --- |
| Grains | 6 | Rice, Noodles, Bread, Oats, Tortillas, Quinoa |
| Vegetables | 5 | Leafy greens, Roots, Mushrooms, Tomatoes, Peppers |
| Fruits | 4 | Citrus, Berries, Bananas, Melon |
| Protein foods | 8 | Eggs, Meat, Poultry, Fish, Beans and lentils, Tofu, Yogurt and cheese, Nuts |
| Drinks | 5 | Pop, Tea, Coffee, Milk, Juice |
| Flavour | 4 | Soy sauce, Olive oil, Chilli, Garlic |
| Sweets and snacks | 4 | Chocolate, Cake, Chips, Ice cream |

## The 17 hidden badges

| Hidden badge | When it appears |
| --- | --- |
| First line | You write your first entry |
| How it felt | You write a feeling for the first time |
| Same again | One dish taught you five things, and all five badges are coloured in |
| One bowl, six pages | One dish has found badges in all six chapters |
| Time traveller | You add a meal from yesterday |
| Fixed it | You correct something the AI sorted wrongly, for the first time |
| Second look | You retell a section with a new meal, for the first time |
| Third time lucky | You get a badge's question right on the third try |
| Not today | You skip a question for the first time |
| Took it apart | One dish comes apart into five foods |
| Hello, bot | You log from Telegram for the first time |
| Read the label | You write down the ingredients on a package for the first time |
| Headline hunter | You see through a made-up nutrition headline |
| A week in words | You finish reading your first weekly summary |
| Welcome back | You return after more than a week away |
| Page turned | A whole chapter is coloured in |
| The last page | The knowledge badges of all six chapters are coloured in |

A hidden badge has no empty place, so nobody can see that one is missing. Opening it on the cover says what it was for.

The order in which code picks badges, and what the three trial entries find, are in [Badge rules](badge-rules.md).

## How to earn a knowledge badge

There are two steps. A right answer colours the badge in and stamps it with the day's date, and that counts as learned.

1. **Find it.** You write a meal, a feeling or a claim that touches it, or you reach the question in its section of the Food Almanac. A pencil outline appears, with the section's one-line summary and a question. Tapping it opens the section.
2. **Answer one question right.** The badge is coloured in and stamped with the date. A wrong answer costs nothing and says why on the spot, and they can choose again right away. A right choice then colours the badge in as usual. If they leave without the right one, the outline stays, and next time there is a different question.

**Code decides which badge you find**

- Every food has a line of badges waiting behind it, and each entry finds the next one. The same bowl of beef noodle soup finds something new 21 times.
- If you wrote a feeling, it looks for a badge about that feeling first.
- Once you are signed in, surprising badges and basic ones take turns, starting with a surprising one. The surprising ones are the nine on the trial list and the 12 uncut sections. All others are basic. How it picks is in the badge rules.
- Badges that build on each other come in order. For example, you find Carbs become glucose before Insulin can appear.
- When there is no new badge, you still get a reply right away. See [When there is no new badge](#when-there-is-no-new-badge).

**When a chapter is nearly complete, you can take its challenge**

- With at most two badges left to colour in, you can take on five questions built from meals you wrote. Four right earns the chapter a big stamp on its first page. You press it yourself: too light and it comes out patchy, long enough and it fills. If you leave before pressing it, it waits there for you. You can take the challenge again at any time.
- Without the challenge, you still find badges from later chapters.
- Someone who already knows the subject can open a chapter and answer for every badge they don't have, one after another. Each right answer colours one in.

**Rules**

- One entry finds at most one new knowledge badge and one new food badge. One day brings at most two new knowledge badges and three new food badges. Eating more doesn't earn more.
- Once learned, nothing needs reviewing. Today opens ready to write. A question can be skipped: the outline stays, and tapping it brings the question back. To be tested again, take the challenge.
- You can earn a knowledge badge without eating the food. Read the example version in the Food Almanac, reach the question and answer it right. This way has no daily limit. A food badge can be marked “I don’t eat this”, and the collection still counts as complete.
- No badge rewards eating less, avoiding a food, or logging many days in a row.
- A badge you have is never taken back, except when you undo the entry you just wrote. After a break, you carry on where you left off.

## When there is no new badge

The best thing about badges is the surprise right after you write a meal. When there is no new knowledge badge, there still has to be an answer on the spot.

There is no new knowledge badge when:

- you already found two today;
- everything behind this dish has been found, for example after 21 bowls of the same beef noodle soup;
- all 47 have been found. By logging alone that takes at least 24 days, and reading the Food Almanac is faster. Level 5 mostly needs claims you heard.

**Give the first of these that exists**

1. A food badge or hidden badge they don't have yet.
2. A section of the Food Almanac that can be retold with this meal. Ask once, for example “Retell this page with today’s soup?”, and change it only if they tap.
3. A section of the Food Almanac they haven't read.
4. None of these: just say it's saved. Don't make something up.

**After all 47**

- Suggest exporting the Food Almanac as a small book.
- The weekly summary carries on, and new questions still appear in the margins.
- No streaks or limited-time badges to keep people here. Finishing and stopping is a good ending.
