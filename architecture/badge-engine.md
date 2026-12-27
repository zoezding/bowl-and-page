# Badge engine

Which knowledge badge an entry brings is decided by rules, not by AI. The rules themselves are in [Badge rules](../product/badge-rules.md). This page says how they run.

They are written in Rego, live in [`policy/`](../policy/README.md), and run inside our server with [swift-opa](https://github.com/open-policy-agent/swift-opa). No other machine is needed.

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge this entry brings | Reading which badges have come up and which are coloured in, and saving the result |
| Which entries fit a section, for the line in its margin | Time zones, and the limit of three food badges a day |
| | Food badges |
| | [Hidden badges](#hidden-badges). They depend on answers, skips and how long someone was away, and one meal doesn't show that |
| | The emergency word list |

## What goes in and out

Swift hands over the foods, feelings and claims of this entry, which badges have come up, and which are coloured in. The rules hand back the `id` of one badge, or nothing. With it comes the food that brought it, if one did, because the outline flies out of that word. It is the same rule on trial and after signing in.

The rules answer one more question, with the same facts: every badge that fits this entry. Swift [saves them with the entry](data.md#the-margin), and so each section knows the latest entry for its margin. For the first entry of a diary, Swift also takes away the ones they have and the one that just came up, and the rest is [“20 more to learn from this bowl”](../product/badge-rules.md#one-list-from-top-to-bottom).

The rule is one list, read [from top to bottom](../product/badge-rules.md#one-list-from-top-to-bottom). It keeps no turns, no days and no badges that wait for others, so nothing else about the past goes in.

**A few more things go in.** The table [Which section uses which column](../content/food-almanac/foods.md#which-section-uses-which-column) needs them:

- which foods were in the same meal, and what else they ate on the same day;
- how long ago the last meal was, for a walk or something like it;
- whether a claim has a percentage in it;
- a few words, such as leftovers, canned or whole wheat. Code finds them, and only in English. We don't ask Claude for them, because every change to its instructions means paying for the reading test again.

[`policy/`](../policy/README.md#what-goes-in-and-out) has the whole list. The words of the entry never go in.

**What each food brings doesn't go in.** The rules read `content/foods.json` themselves. Nothing says which sections are live, because all 47 are, and a test checks that every badge on the list has its page.

## Hidden badges

[The 17](../product/badges.md#the-17-hidden-badges) are decided in Swift, by `HiddenBadges` in `server/Sources/App/Almanac/`. One query looks at everything someone did so far, and saves the ones they earned and don't have yet.

- **It looks after everything that can bring one:** an entry that was just read, a new time, an answer in Today or in the book, a note in a margin, and a week they read to its end. So nothing has to count along, and a badge that was missed once comes the next time.
- **Four can't be seen in the tables,** so whoever calls it says that they just happened: ingredients from a package, a note on a later day, a week that was read, and a headline that was asked its question.
- **An entry counts once it is sorted and doesn't sound serious.** While badges are stopped, none come.
- **They never go through the rules above,** and never take the place of a knowledge badge. Today shows one beside its entry [when that brought nothing else](../product/badges.md#when-there-is-no-new-badge), and the others are on the cover.

## Building it

swift-opa can't read Rego itself. `opa build --target plan` compiles the rules first. `policy/build.sh` does it, together with `content/foods.json`, for our own computers, the tests and the image alike, and the compiled folder isn't committed. The server loads it once, when it starts. Without it, or with a broken one, the server stops right there, so App Platform keeps the version before online.

swift-opa is pinned to exactly 0.0.13. It isn't at 1.0 yet, and that release alone had two breaking changes. Run the tests of the rules before moving to a newer one.

## What we have tried

All 51 rows of the list run in the server since task 2.11. Rego and Swift read the same file of test cases, so they can't drift apart. Every row has entries that fit and entries that only look like it, and the [21 bowls](../product/badge-rules.md#what-if-someone-always-eats-beef-noodle-soup) of beef noodle soup bring their badges in the order of that table.

## If swift-opa lets us down

The rules sit behind one Swift type, `BadgeRules`, in a target of its own in `server/`. If a later version can't run them, we write them as a Swift function. The tests stay the same. For the whole list that wasn't needed: it passed in Swift the first time.
