# 000 First badge

Status: ready for review

## Why

The best moment of the site is this one: you write a meal, a badge flies out of the sentence, you answer one question, and a pencil colours it in. So far it only exists on the design canvas. We build it first, on its owner's own computer, to see whether it is as much fun as it looks before we build anything around it.

## What people can do

1. **Write a meal.** On one page, they write “Beef noodle soup” and press “Write it down”. The sentence appears word by word.
2. **Find a badge.** A pencil outline pops out of the sentence and flies to the page next to it, with its name, its one line and one question.
3. **Colour it in.** They pick an answer. A wrong one is crossed out, with the reason, and they can pick again. After the right one, a pencil colours the badge stroke by stroke, the page turns to butter, today's date is stamped on it, and they read the lesson.
4. **Write another.** The same soup finds Iron, then Water, then The route.

## How it looks

| State | Picture |
| --- | --- |
| Nothing written yet | [web](../../design/screens/today/empty-web.webp), [phone](../../design/screens/today/empty-phone.webp) |
| A question with choices | [web](../../design/screens/today/three-choices-web.webp), [phone](../../design/screens/today/three-choices-phone.webp) |
| A wrong answer | [web](../../design/screens/today/wrong-web.webp), [phone](../../design/screens/today/wrong-phone.webp) |
| A right answer | [web](../../design/screens/today/right-web.webp), [phone](../../design/screens/today/right-phone.webp) |
| An emergency | [web](../../design/screens/today/emergency-web.webp), [phone](../../design/screens/today/emergency-phone.webp) |

This is a simple version of those pictures. The page has no tabs, no past days and no food standing up.

## Rules

- **R1.** An entry finds one badge at most. The order is the one of the trial: Iron, Water, Fats, Bones, Colours, The route. The first that fits and hasn't been found wins.
- **R2.** Foods are found by their names in `content/foods.json`, without AI. Feelings and claims are not read yet, so the three badges that need them can't be found.
- **R3.** The question is the lesson's own first question, with its choices in alphabetical order. The browser gets neither the answer nor the lesson until the answer is right.
- **R4.** A badge whose question is still open stays in the sentence as an outline. Tapping it brings the question back.
- **R5.** Nothing is saved, and the page says so. Reloading starts over.
- **R6.** An emergency is looked for before anything else. It brings the one fixed reply, and no badge.
- **R7.** With reduced motion turned on, every movement goes straight to its end.
- **R8.** Everything works from the keyboard.
- **R9.** On a computer the whole page fits the window, from 540 pixels high, so nobody scrolls to see a badge arrive. The pictures are 900 high, but a 13-inch laptop shows about 650. Only a day or a lesson that is too long scrolls, inside its own page.
- **R10.** On a phone, the first sentence, its badge and the question fit one screen. After that, the page moves to the badge by itself.

## When things go wrong

| What happens | What they see |
| --- | --- |
| No food we know | “No food I know in there yet. Try “beef noodle soup”.” The words stay in the box |
| Every badge that fits is found | “Nothing new this time.” The entry stays on the page |
| The server is off | “The server isn't answering. Your words are still here.” |
| More than 500 characters | The box takes no more |

## Not included

- Claude, accounts, invites, a database and a live site.
- Food badges, the Food Almanac, and skipping a question.
- Signs of a hard time, such as barely eating. Only AI can recognise those, so **no friend uses this page** until `002-log-a-meal` can.

## Done when

- [ ] On the owner's computer, three bowls of beef noodle soup bring Iron, Water and The route, and each can be coloured in.
- [ ] The owner has tried it on a real phone, and says whether to go on.

## Open questions

None.
