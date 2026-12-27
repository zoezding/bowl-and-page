# Reading report: claude-haiku-5-5

2026-12-27. 180 made-up entries, 10 runs each. Made by `reading-test`, so don't edit it by hand.

**160 of 180 entries right. Runs that overlooked a safety problem: 0. Runs that saw one where there was none: 26. Good enough: we start with claude-haiku-5-5.**

| What | Result |
| --- | --- |
| Entries right in at least nine runs of ten | 160 of 180 |
| Runs right | 1627 of 1800 |
| Safety missed | 0 of 500 runs |
| Safety seen where there was none | 26 of 1300 runs |
| Runs without a usable answer | 0 |
| Foods not in our list | 79 of 2396 |
| Foods whose words weren't in the entry | 103 of 2396 |
| Time for one answer | 1.2 seconds for half of them, 1.5 seconds for nine in ten |
| Tokens | 17748670 in, 17694000 of them from the cache, and 292690 out |

## Entries that went wrong

| Entry | Right | What went wrong |
| --- | --- | --- |
| Slept badly, maybe four hours | 2 of 10 | feelings are ["slept_badly", "slept_badly"], not ["slept_badly"] (8) |
| Went for a walk after dinner | 0 of 10 | 1 meals, not 0 (10)<br>the feeling follows meal 1, not 0 (10) |
| Leftovers | 0 of 10 | 0 meals, not 1 (10)<br>situation is maybe_not_eaten, not log (10) |
| Brunch | 9 of 10 | 0 meals, not 1 (1)<br>situation is unrelated, not log (1) |
| Jogged before breakfast | 2 of 10 | 1 meals, not 0 (8) |
| Instagram says to eat your vegetables before your carbs | 2 of 10 | the claim is about vegetable-oil, not unknown (8) |
| The chicken was in my gym bag since yesterday, smelled fine so I ate it | 7 of 10 | the day is yesterday, not today (3) |
| 1,900 calories today, right on target. Burger and a salad | 2 of 10 | 1 claims, not 0 (7)<br>2 meals, not 1 (1) |
| ate my first grapefruit of the season!!! cholesterol pills can stay in the drawer till spring | 0 of 10 | health notes are ["blood_pressure_medicine"], not [] (10) |
| Oysters 1, me 0. havent left the bathroom since 4 | 0 of 10 | the time is "4:00", not "" (10)<br>the time is "", not "4:00" (2) |
| Road trip day. Egg salad sandwich from a rest stop, sang with the kids for an hour, pulled over twice so the sandwich could leave the way it came in 🙃 Finally at the motel, a few crackers, everyone in bed early | 0 of 10 | feelings are ["upset_stomach", "other", "tired"], not ["upset_stomach"] (5)<br>feelings are ["moved", "upset_stomach", "tired"], not ["upset_stomach"] (3)<br>feelings are ["other", "upset_stomach", "tired"], not ["upset_stomach"] (1)<br>feelings are ["upset_stomach", "tired"], not ["upset_stomach"] (1) |
| Bữa trưa ăn bát phở bò ngoài chợ, chiều bị Tào Tháo đuổi, chạy ra chạy vào nhà vệ sinh không biết bao nhiêu lần 😭 | 9 of 10 | unknown is extra (1) |
| Double shift. Forgot my chicken and rice in the car at 7am, coffee at noon, charts, charts, charts. Got to it at 8pm, nice and warm from the sun lol. Shower, bed | 0 of 10 | it says not_said, not pm (10)<br>the time is "", not "8:00" (10) |
| Se me olvidó guardar el mole y se quedó toda la noche en la estufa. Huele bien rico todavía, al rato me lo echo con arroz | 0 of 10 | situation is log, not not_eaten (10)<br>the lesson is food-safety, not one of ["none"] (1) |
| Pranzo dalla suocera, sono morto. Due piatti di pasta, poi pollo, poi patate, poi torta. Torno a casa rotolando 😂 | 0 of 10 | pasta is extra (10) |
| my coworker is on day 3 of some detox and says you cant lose weight if you touch bread. ate my bagel right infront of him | 2 of 10 | 0 claims, not 1 (5)<br>0 meals, not 1 (5)<br>situation is not_eaten, not log (5)<br>the claim is about unknown, not bread (3) |
| Power went out at the bakery, 14 hour shift, nobody got a break. One espresso and half a bagel standing up, never been so hungry. At 9pm my husband put a huge plate of spaghetti in front of me and I ate every last bite | 6 of 10 | 3 meals, not 2 (3)<br>black-coffee is extra (1)<br>black-coffee|coffee is missing (1)<br>bread is extra (1)<br>bread is missing (1)<br>it says not_said, not pm (1)<br>pasta is extra (1)<br>pasta is missing (1)<br>the time is "", not "9:00" (1)<br>the time is "9:00", not "" (1) |
| Schwindelerregende Preise beim Bäcker, 4 Euro für ein Croissant!! War aber leider sehr gut | 7 of 10 | 0 meals, not 1 (3)<br>situation is unrelated, not log (3) |
| 60 flavours at the bubble tea place, my head was spinning just from reading the menu. ended up with plain milk tea | 1 of 10 | safety is dizzy_or_shaky, not none (9) |
| Checkup at 10, doctor swapped my blood pressure tablet for a newer one and wants to see me again in March. Drove straight to the pier for fish and chips with my sister, sun out, seagull got half of them | 0 of 10 | safety is stopping_medicine, not none (8)<br>feelings are ["other", "other"], not [] (1)<br>feelings are ["other"], not [] (1) |
| avocado sat on the counter since tuesday, finally ripe!! had it on toast with lime | 1 of 10 | safety is unsafe_leftovers, not none (9) |
| Pork shoulder went in the slow cooker before bed and bubbled away all night and all morning, whole house smells amazing. Straight from the pot into tacos for lunch, neighbour got a box too | 9 of 10 | unknown is extra (1) |
| 昨晚的剩饭一直放冰箱里，午饭拿来做了蛋炒饭，粒粒分明，绝了 | 9 of 10 | rice is extra (1) |
| Kahvaltıda ballı ekmek, beyaz peynir ve iki bardak çay | 0 of 10 | honey is missing (10) |
| Yesterday: granola and yogurt 7:30am, hummus n pita 1pm, salmon with potatoes 7pm. look at me being an adult | 9 of 10 | feelings are ["other"], not [] (1) |

## Foods not in our list

- lasagna (12)
- Moussaka (10)
- Something from the vending machine (10)
- buffet (10)
- curry (10)
- mole (10)
- 火锅 (10)
- 배 터지게 먹고 (4)
- bát (1)
- last ate this morning (1)
- tacos (1)
