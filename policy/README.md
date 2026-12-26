# Policy

Rego rules that pick the next knowledge badge for an entry.

For now there is one rule, `trial_badge`: what the three entries of someone without an account bring. Its order is in [Badge rules](../product/badge-rules.md#what-the-three-trial-entries-find). The rule for people with an account comes in step 2 of the [build order](../architecture/build-order.md).

## What goes here

| File | What it holds |
| --- | --- |
| `badges.rego` | The rules |
| `badges_test.rego` | Their tests, run with `opa test` |
| `testdata/` | Entries and the badge each should bring, used by the Rego tests and the Swift tests |
| `build.sh` | Compiles the rules into `build/policy/`, which isn't committed |

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge an entry finds | Reading and saving what someone has found |
| What the three trial entries find | Time zones and the daily limit |
| | Food badges and hidden badges |
| | Emergencies |

## What goes in and out

`trial_badge` gets these facts, and hands back one badge `id`, or nothing.

| Fact | What it is |
| --- | --- |
| `foods` | The `id` of each food in the entry. A food we don't recognise is `null` |
| `feelings` | The kind of each feeling, such as `hungry` or `slept_badly` |
| `has_claim` | Whether they wrote something they heard about food |
| `found` | The `id` of each badge they already have |

Step 2 will also need the lessons that are live and the day each badge was found.

In Swift, `BadgeRules` in `server/` asks the rule. [swift-opa](https://github.com/open-policy-agent/swift-opa) can't read Rego directly, so `build.sh` compiles it first.

## Changing a rule

1. Add or change a case in `testdata/` first, and see `opa test policy` fail.
2. Change the rule until it passes.
3. Run `policy/build.sh`, then `swift test --package-path server`.
