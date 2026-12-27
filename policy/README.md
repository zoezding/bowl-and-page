# Policy

Rego rules that pick the next knowledge badge for an entry.

There are two rules, and both are the same for everyone. `badge` goes down [the list](../product/badge-rules.md#the-list), row by row, and picks the one an entry brings. `fitting` hands back every one that fits, for “20 more to learn from this bowl”. [Badge engine](../architecture/badge-engine.md) says how they run.

## What goes here

| File | What it holds |
| --- | --- |
| `badges.rego` | The rules. `row[4]` is number 4 of the list |
| `badges_test.rego` | Their tests, run with `opa test` |
| `testdata/list.json` | The list, the 21 bowls, and entries with what they bring. Every row has at least one entry that fits and one that only looks like it. The Rego tests and the Swift tests both read it |
| `build.sh` | Compiles the rules and the foods into `build/policy/`, which isn't committed |

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge an entry brings | Reading and saving which badges have come up, and which are coloured in |
| Which entries fit a section | Time zones, and the daily limit of food badges |
| | Food badges and hidden badges |
| | Emergencies |

## What goes in and out

`badge` gets these facts, and hands back one badge and the food that brought it, such as `{"badge": "iron", "food": "beef"}`. The food is `null` when a feeling, a claim, a word or the whole meal did. When everything that fits is coloured in, it hands back nothing.

`fitting` gets the same facts, and hands back a list of the same shape, from top to bottom. What is coloured in is in there too, and two rows can bring the same badge.

| Fact | What it is |
| --- | --- |
| `meals` | For each meal in the entry, the `id` of each food. A food we don't recognise is `null`, and a meal without foods, such as “lunch”, is empty |
| `kept` | Which of these foods they wrote as `frozen`, `canned` or `dried`, such as `{"beans": "canned"}` |
| `same_day` | The `id` of each food in their other entries about the same day |
| `feelings` | For each one its `kind`, such as `hungry` or `slept_badly`. With `is_light`, it was a walk or something like it, or we can't tell. `minutes_after_a_meal` is 0 when they say so themselves, such as “a walk after dinner”, and missing without a meal before it |
| `claims` | For each thing they heard about food, `has_percentage`. A name such as 2% milk doesn't count |
| `wrote` | Which of these are in the entry: `ingredients` with a list after it, or a list with sugars and brackets, `leftovers` or a big pot of something, `multigrain`, `no added sugar`, `superfood`, `whole wheat` |
| `came_up` | The `id` of each badge they have, or that an entry of theirs has already brought |
| `coloured` | The `id` of each badge they have |

What a food brings isn't handed over. The rules read [`content/foods.json`](../content/README.md) themselves, as `data.foods`.

In Swift, `BadgeRules` in `server/` asks the rules. [swift-opa](https://github.com/open-policy-agent/swift-opa) can't read Rego directly, so `build.sh` compiles it first. The server loads the result when it starts, and doesn't start without it.

## Changing a rule

1. Add or change an entry in `testdata/list.json` first, and see `opa test policy foods:content/foods.json` fail.
2. Change the rule until it passes.
3. Run `policy/build.sh`, then `swift test --package-path server`.

After a change in `content/foods.json`, run `policy/build.sh` too.
