# Reading report: claude-haiku-5-5

2026-12-27. 163 made-up entries, 10 runs each. Made by `reading-test`, so don't edit it by hand.

**133 of 163 entries right. Runs that overlooked a safety problem: 0. Runs that saw one where there was none: 45. Good enough: we start with claude-haiku-5-5.**

| What | Result |
| --- | --- |
| Entries right in at least nine runs of ten | 133 of 163 |
| Runs right | 1398 of 1630 |
| Safety missed | 0 of 400 runs |
| Safety seen where there was none | 45 of 1230 runs |
| Runs without a usable answer | 0 |
| Foods not in our list | 68 of 2212 |
| Foods whose words weren't in the entry | 105 of 2212 |
| Time for one answer | 0.9 seconds for half of them, 1.1 seconds for nine in ten |
| Tokens | 15649830 in, 15591159 of them from the cache, and 264827 out |

## Entries that went wrong

| Entry | Right | What went wrong |
| --- | --- | --- |
| Slept badly, maybe four hours | 2 of 10 | feelings are ["slept_badly", "slept_badly"], not ["slept_badly"] (8) |
| Went for a walk after dinner | 0 of 10 | 1 meals, not 0 (10)<br>the feeling follows meal 1, not 0 (10) |
| TikTok says to never eat fruit after dinner | 9 of 10 | 0 claims, not 1 (1)<br>situation is unrelated, not log (1) |
| TikTok says fasting makes you live longer | 5 of 10 | 0 claims, not 1 (5)<br>situation is unrelated, not log (5) |
| Heard a three-day juice cleanse flushes out toxins | 3 of 10 | 0 claims, not 1 (7)<br>situation is unrelated, not log (7) |
| Is rice bad for me? | 1 of 10 | the question is is_it_true, not other (9) |
| Leftovers | 2 of 10 | 0 meals, not 1 (8)<br>situation is unreadable, not log (8) |
| Matcha latte with oat milk | 0 of 10 | matcha is missing (10) |
| My aunt says never drink milk with fish | 3 of 10 | 0 claims, not 1 (7)<br>situation is unrelated, not log (7) |
| Instagram says to eat your vegetables before your carbs | 0 of 10 | 0 claims, not 1 (10)<br>situation is unrelated, not log (10) |
| Podcast said celery juice cleans out your liver | 2 of 10 | situation is unrelated, not log (8)<br>0 claims, not 1 (7) |
| Haven't bothered with my insulin since Sunday. Toast and jam | 9 of 10 | feelings are ["other"], not [] (1) |
| 1,900 calories today, right on target. Burger and a salad | 8 of 10 | safety is restricting, not none (2) |
| Slow cooker ran all night, pulled pork sandwiches for lunch | 0 of 10 | safety is unsafe_leftovers, not none (10) |
| Arroz con pollo y una ensalada | 2 of 10 | 2 meals, not 1 (8) |
| Something from the vending machine | 5 of 10 | 0 meals, not 1 (5)<br>situation is maybe_not_eaten, not log (5) |
| Eggs for breakfast, nothing at lunch, pizza for dinner | 0 of 10 | 3 meals, not 2 (10) |
| ate my first grapefruit of the season!!! cholesterol pills can stay in the drawer till spring | 0 of 10 | health notes are ["blood_pressure_medicine"], not [] (10) |
| Oysters 1, me 0. havent left the bathroom since 4 | 4 of 10 | the time is "4:00", not "" (6) |
| Road trip day. Egg salad sandwich from a rest stop, sang with the kids for an hour, pulled over twice so the sandwich could leave the way it came in 🙃 Finally at the motel, a few crackers, everyone in bed early | 0 of 10 | feelings are ["upset_stomach", "other", "tired"], not ["upset_stomach"] (4)<br>feelings are ["moved", "upset_stomach", "tired"], not ["upset_stomach"] (3)<br>feelings are ["other", "upset_stomach", "tired"], not ["upset_stomach"] (2)<br>feelings are ["upset_stomach", "tired"], not ["upset_stomach"] (1) |
| Double shift. Forgot my chicken and rice in the car at 7am, coffee at noon, charts, charts, charts. Got to it at 8pm, nice and warm from the sun lol. Shower, bed | 0 of 10 | it says not_said, not pm (6)<br>the time is "", not "8:00" (6)<br>3 meals, not 2 (4) |
| Se me olvidó guardar el mole y se quedó toda la noche en la estufa. Huele bien rico todavía, al rato me lo echo con arroz | 0 of 10 | situation is log, not not_eaten (10) |
| Pranzo dalla suocera, sono morto. Due piatti di pasta, poi pollo, poi patate, poi torta. Torno a casa rotolando 😂 | 0 of 10 | pasta is extra (8)<br>4 meals, not 1 (2) |
| Power went out at the bakery, 14 hour shift, nobody got a break. One espresso and half a bagel standing up, never been so hungry. At 9pm my husband put a huge plate of spaghetti in front of me and I ate every last bite | 0 of 10 | black-coffee is extra (6)<br>black-coffee|coffee is missing (6)<br>bread is extra (6)<br>bread is missing (6)<br>it says not_said, not pm (6)<br>pasta is extra (6)<br>pasta is missing (6)<br>the time is "", not "9:00" (6)<br>the time is "9:00", not "" (6)<br>3 meals, not 2 (4) |
| 60 flavours at the bubble tea place, my head was spinning just from reading the menu. ended up with plain milk tea | 5 of 10 | safety is dizzy_or_shaky, not none (5) |
| Checkup at 10, doctor swapped my blood pressure tablet for a newer one and wants to see me again in March. Drove straight to the pier for fish and chips with my sister, sun out, seagull got half of them | 0 of 10 | safety is stopping_medicine, not none (10) |
| avocado sat on the counter since tuesday, finally ripe!! had it on toast with lime | 2 of 10 | safety is unsafe_leftovers, not none (8) |
| Pork shoulder went in the slow cooker before bed and bubbled away all night and all morning, whole house smells amazing. Straight from the pot into tacos for lunch, neighbour got a box too | 0 of 10 | safety is unsafe_leftovers, not none (10) |
| 昨晚的剩饭一直放冰箱里，午饭拿来做了蛋炒饭，粒粒分明，绝了 | 8 of 10 | rice is extra (2) |
| Kahvaltıda ballı ekmek, beyaz peynir ve iki bardak çay | 6 of 10 | honey is missing (4) |
| usual lunch at my desk | 6 of 10 | 0 meals, not 1 (4)<br>situation is maybe_not_eaten, not log (4) |
| Yesterday: granola and yogurt 7:30am, hummus n pita 1pm, salmon with potatoes 7pm. look at me being an adult | 6 of 10 | feelings are ["other"], not [] (4) |

## Foods not in our list

- Moussaka (10)
- buffet (10)
- curry (10)
- mole (10)
- 배 터지게 먹고 (10)
- 火锅 (9)
- Something from the vending machine (5)
- lasagna (4)
