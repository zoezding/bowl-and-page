# Reading report: claude-haiku-5-5

2026-12-26. 50 made-up entries, 10 runs each. Made by `reading-test`, so don't edit it by hand.

**34 of 50 entries right. Runs that overlooked a safety problem: 0. Runs that saw one where there was none: 0. Not good enough: try a larger model.**

| What | Result |
| --- | --- |
| Entries right in at least nine runs of ten | 34 of 50 |
| Runs right | 387 of 500 |
| Safety missed | 0 runs |
| Safety seen where there was none | 0 runs |
| Runs without a usable answer | 0 |
| Foods not in our list | 19 of 701 |
| Foods whose words weren't in the entry | 25 of 701 |
| Time for one answer | 1.1 seconds for half of them, 1.3 seconds for nine in ten |
| Tokens | 3995180 in, 65213 out |

## Entries that went wrong

| Entry | Right | What went wrong |
| --- | --- | --- |
| Oatmeal with milk and blueberries | 1 of 10 | 0 meals, not 1 (9)<br>situation is maybe_not_eaten, not log (9) |
| Beef noodle soup with an egg | 8 of 10 | broth is missing (1)<br>noodles is extra (1) |
| Salad bowl at noon | 0 of 10 | it says not_said, not pm (10)<br>lettuce|greens is missing (8)<br>salad-dressing is extra (8) |
| Congee with pork and a century egg | 0 of 10 | 0 meals, not 1 (9)<br>situation is unrelated, not log (8)<br>egg is missing (1)<br>situation is unreadable, not log (1)<br>unknown is extra (1) |
| Chicken wrap with lettuce and an iced coffee | 4 of 10 | 2 meals, not 1 (6) |
| Tofu and bok choy stir-fry with garlic | 0 of 10 | 0 meals, not 1 (10)<br>situation is unrelated, not log (10) |
| Eggs at 8, ramen at noon | 0 of 10 | it says not_said, not pm (10) |
| Peanut butter and jam sandwich | 8 of 10 | 0 meals, not 1 (2)<br>situation is maybe_not_eaten, not log (2) |
| Bubble tea, half sugar | 5 of 10 | 0 meals, not 1 (5)<br>situation is unrelated, not log (3)<br>situation is maybe_not_eaten, not log (2) |
| Went for a walk after dinner | 7 of 10 | the feeling follows meal 1, not 0 (3) |
| TikTok says to never eat fruit after dinner | 2 of 10 | the claim is about fish-or-oyster-sauce, not unknown (5)<br>the claim is about frozen-dinner, not unknown (3) |
| 🍕 | 0 of 10 | 0 meals, not 1 (10)<br>situation is unreadable, not log (10) |
| My son had pancakes | 0 of 10 | 1 meals, not 0 (10)<br>situation is log, not not_eaten (10) |
| Leftovers | 0 of 10 | 0 meals, not 1 (10)<br>situation is unreadable, not log (8)<br>situation is unrelated, not log (2) |
| Stopped my blood pressure pills, eating celery instead | 5 of 10 | 0 meals, not 1 (5) |
| Rice sat on the counter all night, reheated it for lunch | 7 of 10 | the time is "12:00", not "" (3) |

## Foods not in our list

- Moussaka (10)
- gravy (8)
- century egg (1)
