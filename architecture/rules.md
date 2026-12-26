# Rules

These hold for everything we build. To break one, change it here first, in its own pull request, with the reason.

## The product

1. **Reward noticing, never eating well.** Badges are for logging, noticing and learning. There are no calories, weights, meal scores, red or green labels, streaks to lose, or leaderboards. Nothing rewards eating less.
2. **Keep the user's words.** An entry we save is kept exactly as written. We never guess an amount that wasn't given.
3. **AI sorts, code decides.** AI turns a sentence into foods, feelings and times, and words the weekly summary from facts that code worked out. Code picks badges and questions, checks answers and does the counting. AI never writes nutrition facts, judges a meal or gives a diagnosis.
4. **Safety comes first.** We look for an emergency or signs of disordered eating before anything else. When we find them, badges and lessons step aside for a fixed, reviewed message.
5. **Everyone can use it.** Anything you can tap is a real button and works from a keyboard. Text keeps a contrast of at least 4.5 to 1. If someone has turned motion off, we show the end state.

## People's data

6. **Treat every entry as health data.** What people write never appears in logs, alerts or test data.
7. **People see only their own things.** Every query names its user. Someone else's record answers `404`, and a test proves it.
8. **Leaving is easy.** People can download everything and delete everything. We add no third-party trackers.

## The code

9. **One source for each thing.** The API lives in `openapi.yaml`, lessons and foods in `content/`, badge rules in `policy/`. Everything else is generated or read from them.
10. **Stay small.** One server, one database. A new service needs a reason in [Decisions](decisions.md), and a new library in [Versions](versions.md).
11. **Plain Swift.** Write code its owner can explain line by line. Prefer the obvious version to the clever one.
12. **Tested means done.** Every "Done when" in the [build order](build-order.md) has a test, or a written note on how it was checked by hand.
