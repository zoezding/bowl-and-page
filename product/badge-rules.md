# Badge rules

One dish can keep finding new badges because every food has a line of badges waiting behind it. This page says how that line is ordered, and how food badges and hidden badges are given. How to earn a badge and take a challenge is in [Badges](badges.md).

The rules are written in Rego in `policy/`, and [Badge engine](../architecture/badge-engine.md) says how they run. What each section needs from a meal is in [the food table](../content/food-almanac/foods.md#which-section-uses-which-column).

## What if someone always eats beef noodle soup?

A bowl of soup holds several foods, and each has a line of badges behind it. Every time you write it, you find the next one. This bowl has noodles, beef, an egg, bok choy and broth. By what each section needs, it can find 21 badges.

Someone who signs in without a trial finds them in this order. Odd turns are surprising and even turns are basic. From the 18th on, only basic ones are left.

| Time | Badge | It comes from | Chapter |
| --- | --- | --- | --- |
| 1 | Iron | Beef | 3 |
| 2 | Grain foods | Noodles | 0 |
| 3 | Water | Broth | 1 |
| 4 | Protein foods | Beef and egg | 0 |
| 5 | Fats | Egg | 1 |
| 6 | Vegetables and fruits | Bok choy | 0 |
| 7 | Bones | Bok choy | 3 |
| 8 | The plate picture | The whole bowl | 0 |
| 9 | Colours | Bok choy | 3 |
| 10 | Carbohydrates | Noodles | 1 |
| 11 | The route | The whole bowl | 2 |
| 12 | Protein | Beef and egg | 1 |
| 13 | Taking a dish apart | The whole bowl | 0 |
| 14 | Fibre | Bok choy | 1 |
| 15 | Small but needed | Beef | 3 |
| 16 | Carbs become glucose | Noodles | 2 |
| 17 | Glycemic index | Noodles | 2 |
| 18 | Eating foods together | Noodles, meat and greens | 2 |
| 19 | Insulin | Noodles | 2 |
| 20 | Sodium and potassium | Broth | 3 |
| 21 | Energy helpers | Beef and egg | 3 |

After 21, this bowl has nothing new for now. It can tell an old section again, or suggest a section of the Food Almanac they haven't read.

## The order, decided by code

1. If the person wrote a feeling, look for a badge about that feeling first.
2. Only choose a badge whose earlier ones have been found. For example, Insulin comes after Carbs become glucose.
3. Once signed in, surprising and basic badges take turns, starting with a surprising one. Look at which kind the last meal found, and give the other kind this time. If nothing of that kind fits, give the other.
4. **Surprising:** go through the nine sections of [the trial list](#what-the-three-trial-entries-find) first, then [the 12 uncut sections](food-almanac.md#the-12-uncut-sections). Take the first one from the top that fits. What fits is under “Meals that fit” in each section. All other badges are basic.
5. **Basic:** the lowest chapter comes first. Within a chapter, start with the food that hasn't come up for the longest time. If two are equal, the order is grains, protein foods, vegetables and fruits, soups and drinks, whole dishes. If they are still equal, follow the order in the book.

## What the three trial entries find

Someone who isn't signed in writes only three entries. So they don't follow the usual order, but choose from the nine sections below. None of the nine builds on another, and all are a little surprising.

| They write | They find | Its one line |
| --- | --- | --- |
| Hungry again soon, slept badly, stressed | Hunger has many causes | It’s about your day, not only your food. |
| Full, or full for a long time | What keeps you full | Why some breakfasts last until lunch. |
| A claim they heard | Link or cause | Together isn’t the same as because. |
| Beef, beans or tofu | Iron | How oxygen gets a ride. |
| Soup, a drink, cucumber or oranges | Water | You eat it as well as drink it. |
| Butter, oil, nuts, avocado or salmon | Fats | It does more than add flavour. |
| Milk, yogurt or cheese | Bones | Calcium builds. Vitamin D lets it in. |
| Carrots, sweet potato, pumpkin, spinach or kale | Colours | Colour is a clue, not a code. |
| Any other meal | The route | Where a meal goes, and how long it takes. |

- Go from the top and take the first one that fits and hasn't been found. Once all have been found, use the usual order.
- “Any other meal” also means one with only foods we don't recognise. An alcoholic drink is written down like anything else, but never brings a badge.
- Three bowls of beef noodle soup, for example, find Iron, Water and The route.
- After signing in, surprising and basic badges take turns, and a found badge never comes up again. Someone who wrote beef noodle soup three times in the trial and keeps writing it finds Fats, Grain foods, Bones and Protein foods next.

## Food badges

You get one the first time you write that food. If an entry has several new foods, give the badge of the first one in the sentence. The others wait until they are written again.

Sweets and snacks have badges too, the same size as those of vegetables. All 36 are at the back of the Food Almanac, in Foods, A to Z, in alphabetical order. The list is [The 36 food badges](badges.md#the-36-food-badges).

The sentence that comes with each food badge is in [`content/food-facts/`](../content/food-facts/README.md).

## Hidden badges

They have no empty place. A hidden badge appears on the cover of the Food Almanac once you have it, and opening it says what it was for. The list is [The 17 hidden badges](badges.md#the-17-hidden-badges).

## Why not levels to unlock?

| Idea | What people see | What is good | The problem |
| --- | --- | --- | --- |
| Six levels, like Duolingo | One path, with later levels locked | It's clear where to go | Today's feeling is explained in Level 2, and that is still locked |
| 100 badges in any order | A wall. What you write is what you find | Surprising, and about what you ate | You may find insulin before you know what a carbohydrate is |
| **Badges in front, levels behind. This is the one we use** | A book in six chapters with badges on its cover, and nothing locked | Surprising, and still in order | Every badge needs its earlier ones written down |

[Swarm's collection](https://techcrunch.com/2015/08/20/swarm-gets-back-into-the-game-with-leaderboards/amp/) also has 100 stickers, and [checking in more often levels them up](https://www.engadget.com/2017-08-08-swarm-5.html).
