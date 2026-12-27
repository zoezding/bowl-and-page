# Movement

How everything that moves is built. What people see, and when, is in [Movement](../product/movement.md) and [Home](../product/home-and-sign-in.md#home-a-table-of-food).

The look follows [`design/`](../design/README.md): pictures in [`design/screens/`](../design/screens/README.md), code in [`design/canvas/`](../design/canvas/README.md). The names in the third column are files and functions there. An early React version of the colouring is [`design/motion/PencilBadge.jsx`](../design/motion/PencilBadge.jsx).

Rows without a step belong to step 2.

| Where | What you see | How we build it |
| --- | --- | --- |
| Today, after writing | The sentence appears word by word. When it reaches a food, that food stands up. A pencil outline comes out of the sentence and flies to its page, and then the question comes. Zoe chose this moment, so build it as it was settled | CSS animation for the words and for standing up. The flight is a small spring of our own: `fly` in `Book-Web` |
| Today, a right answer | A pencil colours the badge in, stroke by stroke, in 2.6 seconds. At 1.5 seconds, butter starts to spread over that page | Our own, about 100 lines: `colour` in `Book-Web`. Every stroke is a path of its own in the SVG, 280 on average |
| Today, after the colouring | The date stamp comes down | CSS animation |
| Past days | A row of folds under the book, one for each day. Tap one and the paper turns to that day. "Back to today" comes back. On a phone they run down the end of the page | `TURN` in `Day-Web`. It turns the way chapters do, with the same `TurningPage.tsx` and `turning.ts`. The day is in the address, so the way back in the browser turns the paper back |
| Turning to a past day | The foods of that day stand up, at most four for each sentence. Moving the pointer left and right shifts the near ones against the far ones | `stand` in `Day-Web`. On the site it is `Foods.tsx`, with CSS only. Each drawing is a picture of its own, because a page never shows more than eight. Its white edge is part of the picture. In the design it is a live `drop-shadow`, which slows Safari down. They wait until the paper lies |
| Cover of the Food Almanac | Badges are stickers. You can drag and throw them, and they push each other away. Tap one, and it glides out of the pile to its slip. Its date is pressed on there, and when it is put back it falls | A small piece of physics: `PILE` in `Notes-Web`, and `pile.ts` on the site. The lifted sticker hangs on a soft spring and touches nothing. With motion turned off it is there at once. When nothing moves, it stops drawing |
| Cover of the diary, on the page for signing in. **Step 0** | Foods lie on it. You can pick them up and throw them | `pile.ts`, the same as on the cover of the Food Almanac |
| A section of the Food Almanac | As the page opens, everything the text talks about stands up, one after another. Pointing at a sentence fades the rest. The question is beside it, and a right answer only moves the page with the badge | `LES` in `Notes-Web`. On the site the left page is `SectionPage.tsx` and the right one `BadgePage.tsx`, and neither knows what the other is doing. The code for a phone and a computer is the same here, so write one component and only lay it out differently |
| The text of *Colours* | You rub off the green pencil that covers one sentence | `RUB` in `Notes-Web` |
| A chapter challenge, passed | Hold the big stamp and let go. Too light and it's patchy, long enough and it fills | `Stamp`, drawn on a plain canvas. Four saved numbers draw the same stamp again, because the grain of the ink is never random. On the site `handStamp.ts` is the wooden stamp and `ink.ts` the print. With motion turned off, or from the keyboard, one press is a full stamp in the middle |
| Home | As it opens, the light moves to the present and the foods land on the table. Sit down, and the table lies flat while the foods stand up. Pick one up to see a small card | Our own: `Stage` in `Seat-Web`. One function turns a place on the table into a place on the screen. Each food only changes its `transform`. Standing up and landing use a spring. The light's shader takes eight more numbers, to lie flat with the table. When nothing moves, stop drawing |
| The name tag of an invite. **Step 0** | It lands on the plate, moves behind it when they sit down, and is taped to the first page of the diary after signing in | CSS animation, in `Seat-Web` and `Day-Web` |
| The contents of the Food Almanac | A chapter unfolds its pages row by row while the other one folds up. A white slip slides to the page they open. On a phone the whole strip drops down over the page | CSS only: `Contents.module.css`. `--unfolded` goes from 0 to 1 and is registered with `@property`, so it can move. Every row works out its own angle and height from it. The pages of all chapters are in the page all the time, and closed ones are `inert`. A browser that doesn't know `@property` opens them at once |
| After a right answer, the badge flies to the contents. **Only on a computer** | A copy of it peels off the page and flies in an arc to its line, where it becomes the sticker | `flight.ts`, with the browser's own `animate`. The contents leave the sticker out until it lands. `BadgePage.tsx` waits for the landing before the badge acts. `FLY` in `Notes-Web` |
| Changing chapters | Paper turns fold by fold behind the contents, which stay where they are. The chapters in between pass by with their own colours and badges, in pencil or in colour | `TURN` in `Notes-Web`. On the site it is `turning.ts`, which only knows two pages and what lies between them, so past days and tabs can use it too |
| Changing tabs | The whole site is one long sheet, turned fold by fold. Swiping works on a phone. On a computer, "Step back" shows all four pages as one sheet | `Move-Web`. Each fold has its own angle and place, with CSS `perspective` and `rotateY`, and no nested `preserve-3d`. What turns is a copy of the two pages, and the real page only shows once it stops, so scrolling and selecting text still work. **It's switched off in the design:** `paper()` skips a page that has `tb`, and now all four do. Leave that condition out |
| Every page | The light follows the time of the meal | One WebGL layer over the page that lets clicks through. Leaves are drawn at most 30 times a second. On a phone, and in the evening, it stops once the light has changed. Without WebGL there is no light, and everything else still works. On the site it is one layer, `PageLight.tsx`, and a page lies in it once it calls `usePageLight`, with an hour if it has one. Home draws its own with the same `light.ts`, because there it lies on the table. Small words get a little darker in it, and more so when the sun is low, so they keep 4.5 to 1: `data-light` in `page.css` |
| Week. **Step 5** | Drag the sun, and light and shadows follow. Tap a food, and the days that had it stand up while the others lie down | `Week-Web` |
| Opening of Level 5. **Step 6** | Each of the four questions you open makes one word drop out of the headline. Once all four are open, a rewritten sentence takes its place | Not in the design files yet |
| The last page of the book. **Step 6** | Tap the bowl and it gets smaller, while the ending grows by a paragraph. In the end the bowl shrinks into the book's last full stop | Not in the design files yet |

## The badge that acts by itself

After a right answer, the badge acts out what it teaches, on a card with its words. The picture takes the height that the words on the page leave, and `ActingBadge.tsx` keeps room for the longest words from the start. The code for all 47 sections is in `design/canvas/Act.dc.html`, drawn on a plain canvas without a library.

- On the site it is `web/src/acts/`. `stage.ts` has the pencils, the springs and the hands, and `badge.ts` cuts a badge into pieces.
- `scenes/` has one short file for each section, and none depends on another. It is only fetched when its badge acts. These files were turned from the design's code into files of their own by a script, so they are plain JavaScript and still have the design's short names.
- A scene asks for its words by their number: `spoken[2]` is the third of the `lines` under `animation` in its lesson, and `written[0]` the first of `drawn`. A test checks that they are there. Whoever adds or removes a line changes the numbers in the scene too.
- The pictures are cut out of the coloured badge SVGs. If a badge is drawn again, check how its section cuts it.

## Rules for all of them

- If someone turned motion off in their system, show the end state at once.
- No 3D engine, and no ready-made library for turning pages.
- **Turning paper is one component.** In the design, changing tabs, changing chapters and turning to a past day are three pieces of code. When a phone is too slow, the turn becomes an ordinary slide: once one turn has drawn fewer than 25 pictures a second, the next ones slide. Only the one for tabs can do that now, and the shared one has to do it everywhere.
- Dragging a meal into the text of a section isn't in v0. It waits [for later](../product/food-almanac.md#later-told-with-your-own-meals), and its code is `MEAL` in `Notes-Web`.
- None of this has been tried on a real phone. Do that first, with the colouring in step 2.
