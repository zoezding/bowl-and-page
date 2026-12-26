# Badge engine

Which knowledge badge an entry finds is decided by rules, not by AI. The rules themselves are in [Badge rules](../product/badge-rules.md). This page says how they run.

They are written in Rego, live in [`policy/`](../policy/README.md), and run inside our server with [swift-opa](https://github.com/open-policy-agent/swift-opa). No other machine is needed.

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge this entry finds | Reading which badges they already found, and saving the result |
| What the three trial entries find | Time zones, and the limits for each day |
| | Food badges |
| | Hidden badges. They depend on answers, skips and how long someone was away, and one meal doesn't show that |
| | The emergency word list |

## What goes in and out

Swift hands over the foods, feelings and claims of this entry, the sections that are live, and the day each badge was found. The rules hand back the `id` of one badge, or nothing.

**From step 2 on, five more things go in.** The table [Which section uses which column](../content/food-almanac/foods.md#which-section-uses-which-column) needs them:

- the other foods they wrote on the same day;
- which meal a feeling belongs to;
- how long ago the last meal was;
- the day each food last came up in a lesson;
- whether the last meal found a surprising badge or a basic one.

## Building it

swift-opa can't read Rego itself. `opa build --target plan` compiles the rules first. `policy/build.sh` does it, for the tests and for the image alike, and the compiled folder isn't committed. The `Dockerfile` gets a step for it once the server uses them.

swift-opa is pinned to exactly 0.0.13. It isn't at 1.0 yet, and that release alone had two breaking changes. Run the tests of the rules before moving to a newer one.

## What we have tried

The rule for the trial has run in Swift. Rego and Swift read the same file of test cases, so they can't drift apart. Three bowls of beef noodle soup bring Iron, Water and The route, in that order. The table of 21 bowls is written in step 2, in the order that [Badge rules](../product/badge-rules.md#what-if-someone-always-eats-beef-noodle-soup) gives now.

## If swift-opa lets us down

The rules sit behind a Swift protocol, in the target `BadgeRules` in `server/`. If the 21 rows don't pass in Swift within three days, we write the rules as a Swift function. The tests stay the same.
