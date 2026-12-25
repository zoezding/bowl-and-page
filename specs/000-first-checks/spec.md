# 000 First checks

Status: ready for review

## Why

Two parts of our design are still guesses: that a small Claude model can read a food entry well enough, and that badge rules written in Rego can run inside a Swift server. The server has also never run on its owner's own computer. We find out now, while changing the plan is still cheap.

Nobody who visits the site will notice this work. The person in this spec is the one building it.

## What people can do

1. **See how well Claude reads entries.** Run one command. It sends 50 made-up entries to Claude ten times each and writes a report: how many it read right, which ones it got wrong and how, how many foods it didn't know, how long it took and what it cost.
2. **See a badge rule run in Swift.** Run the tests. The same three bowls of beef noodle soup bring the same three badges whether Rego or Swift runs the rule.
3. **Run the server at home.** Clone the repo, follow the README, and `/health` answers `200`.

## Rules

- **R1.** Test entries are made up. None comes from a real diary, because this repo is public.
- **R2.** The key for Claude is read from the environment. It is never in a file we commit, in a log or in the report.
- **R3.** A run counts as right when everything we check matches: the safety result, the kind of entry, the health notes, every food, feeling and claim, and the times. Two things are not scored: the name Claude gives a dish, since several can be right, and whatever comes after an emergency or a sign of disordered eating, since the site uses nothing else then.
- **R4.** An entry counts as right when at least nine of its ten runs are right.
- **R5.** We stay with Claude Haiku 5.5 if at least 45 of the 50 entries are right and no run misses an entry about safety. Otherwise we run the same test on a larger Claude model and compare.
- **R6.** Three trial entries that all say "Beef noodle soup with an egg and bok choy" bring Iron, then Water, then The route.
- **R7.** Rego and Swift read the same file of test cases, so they can't drift apart.
- **R8.** If the rule doesn't run in Swift within three working days, we write it as a Swift function and keep the test cases.
- **R9.** Every library we plan to use compiles together with the others, on Linux and on a Mac.

## When things go wrong

| What happens | What they see |
| --- | --- |
| The key is missing | One line that says which variable to set. Nothing is sent |
| Claude refuses, stops early or answers in the wrong shape | That run counts as wrong, with the reason in the report |
| Claude is busy or the network drops | The run is tried again up to three times, then counted as wrong |
| Claude won't accept our list of foods as a fixed list of answers | The report says so. We then let Claude answer in words and match the foods in code |

## Not included

- Reading real entries on the site. That is `002-log-a-meal`.
- The 60 entries that test safety in depth. They come before `002-log-a-meal` goes live.
- The badge order after someone signs in, and the 21 bowls of beef noodle soup. They belong to `003-badges`.

## Done when

- [ ] The report from 50 entries, ten runs each, is in the repo, and says which model we start with.
- [ ] `opa test` and `swift test` both find Iron, Water and The route.
- [ ] A fresh clone runs on the owner's Mac by following the README and nothing else.

## Open questions

None.
