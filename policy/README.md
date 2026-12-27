# Policy

Rego rules that pick the next knowledge badge for an entry.

For now there is one rule, `trial_badge`: the [first nine](../product/badge-rules.md#first-nine-that-surprise) of the badge list, which is what the three entries of a trial mostly bring. The rest of [the list](../product/badge-rules.md#the-list) comes in step 2 of the [build order](../architecture/build-order.md), and then one rule serves everyone.

## What goes here

| File | What it holds |
| --- | --- |
| `badges.rego` | The rules |
| `badges_test.rego` | Their tests, run with `opa test` |
| `testdata/` | Entries, the badge each should bring and the food that brought it, used by the Rego tests and the Swift tests |
| `build.sh` | Compiles the rules into `build/policy/`, which isn't committed |

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge an entry brings | Reading and saving which badges have come up, and which are coloured in |
| Which entries fit a section | Time zones, and the daily limit of food badges |
| | Food badges and hidden badges |
| | Emergencies |

## What goes in and out

`trial_badge` gets these facts, and hands back one badge and the food that brought it, such as `{"badge": "iron", "food": "beef"}`. The food is `null` when a feeling, a claim or the whole meal did. When no new badge fits, it hands back nothing.

| Fact | What it is |
| --- | --- |
| `foods` | The `id` of each food in the entry. A food we don't recognise is `null` |
| `feelings` | The kind of each feeling, such as `hungry` or `slept_badly` |
| `has_claim` | Whether they wrote something they heard about food |
| `found` | The `id` of each badge an entry of theirs has already brought |

Step 2 will also need the lessons that are live, and which badges are coloured in.

In Swift, `BadgeRules` in `server/` asks the rule. [swift-opa](https://github.com/open-policy-agent/swift-opa) can't read Rego directly, so `build.sh` compiles it first. The server loads the result when it starts, and doesn't start without it.

## Changing a rule

1. Add or change a case in `testdata/` first, and see `opa test policy` fail.
2. Change the rule until it passes.
3. Run `policy/build.sh`, then `swift test --package-path server`.
