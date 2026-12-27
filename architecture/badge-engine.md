# Badge engine

Which knowledge badge an entry brings is decided by rules, not by AI. The rules themselves are in [Badge rules](../product/badge-rules.md). This page says how they run.

They are written in Rego, live in [`policy/`](../policy/README.md), and run inside our server with [swift-opa](https://github.com/open-policy-agent/swift-opa). No other machine is needed.

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge this entry brings | Reading which badges have come up and which are coloured in, and saving the result |
| Which entries fit a section, for the line in its margin | Time zones, and the limit of three food badges a day |
| | Food badges |
| | Hidden badges. They depend on answers, skips and how long someone was away, and one meal doesn't show that |
| | The emergency word list |

## What goes in and out

Swift hands over the foods, feelings and claims of this entry, the sections that are live, which badges have come up, and which are coloured in. The rules hand back the `id` of one badge, or nothing. With it comes the food that brought it, if one did, because the outline flies out of that word. It is the same rule on trial and after signing in.

The rule is one list, read [from top to bottom](../product/badge-rules.md#one-list-from-top-to-bottom). It keeps no turns, no days and no badges that wait for others, so nothing else about the past goes in.

**From step 2 on, three more things go in.** The table [Which section uses which column](../content/food-almanac/foods.md#which-section-uses-which-column) needs them:

- the other foods they wrote on the same day;
- which meal a feeling belongs to;
- how long ago the last meal was.

## Building it

swift-opa can't read Rego itself. `opa build --target plan` compiles the rules first. `policy/build.sh` does it, for our own computers, the tests and the image alike, and the compiled folder isn't committed. The server loads it once, when it starts. Without it, or with a broken one, the server stops right there, so App Platform keeps the version before online.

swift-opa is pinned to exactly 0.0.13. It isn't at 1.0 yet, and that release alone had two breaking changes. Run the tests of the rules before moving to a newer one.

## What we have tried

The first nine rows of the list run in the server. Rego and Swift read the same file of test cases, so they can't drift apart. Three bowls of beef noodle soup bring Iron, Water and The route, in that order. The other rows are written in step 2, with the table of [21 bowls](../product/badge-rules.md#what-if-someone-always-eats-beef-noodle-soup) as their test.

## If swift-opa lets us down

The rules sit behind one Swift type, `BadgeRules`, in a target of its own in `server/`. If the 21 rows don't pass in Swift within three days, we write the rules as a Swift function. The tests stay the same.
