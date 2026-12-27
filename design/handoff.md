# Design handoff

What a picture can't show: what happens when you touch something, how many there can be, how fast it moves, and what to do at the edges.

The [pictures](screens/README.md) show the layout, and the [boards](canvas/README.md) hold the code they were drawn with. What people can do is in [`product/`](../product/overview.md). If it disagrees with this page, the product pages are right. How each movement is built is in [Movement](../architecture/movement.md).

## Everywhere

- **The name is Bowl & Page,** on Home, on Sign in and at the top of every page. Always with &, never with "and".
- **There are four tabs:** Today, Almanac, Week and Settings. The current one is wine. Signed out, there are Almanac, Week and Sign in.
- **Today and the Food Almanac are one pop-up book.** What you ate stands up from the paper, and the words are below it. Settings and the Telegram page use the same folded paper.
- **Plates belong to the signed-out home page, and nowhere else.** The one exception is the badge and the animation of *The plate picture*, because that section is about the plate in Canada's Food Guide.
- **Whatever you can drag also has a button or a tap,** and works from the keyboard.
- **If someone turned motion off, show the end at once.** That includes the name tag, turning paper, the foods that stand up and the stamp.
- **Leave the moment after writing a meal alone.** The sentence appears, the outline flies out, the question comes. Zoe settled it as it is, so its layout, words and order stay, whatever changes around it.

### When to use which colour

The colours and what they mean are in the [design guide](README.md#colours), and their values in [`palette.css`](palette.css).

- **Butter only comes with a right answer.** The whole page turns butter, and the word they just learned gets butter pencil strokes in the sentence. An open question doesn't get it, and neither does a new food badge. The only other butter is one fold in the contents.
- **Ink wash is only for main buttons.** Covers are light paper, for the diary and the Food Almanac alike, and body text is near-black.
- **While a question is open,** the hint is wine, and words that can't be tapped turn grey.
- **On the folds of past days,** badges are grey until you touch them. The stickers in the contents of the Food Almanac are always in colour.
- **Green and orange pencil** only appear in one sentence of *Colours*. They count as a drawing.

## Home

- **After the first entry,** Home turns into the first page of the diary, as in `today/trial-first`.
- **The edge of the plate holds up to five foods.** More than that only go into the sentence.
- **Light and shadows follow the visitor's own time.** The boards are fixed at noon and at night.
- **Without an invite,** tapping a food puts one small fact on the plate.
- **Words that have nothing to do with food:** the big words on the plate become "Not saved.", with "It is food. Save it anyway" below.
- **An emergency:** the slip with the two ticks doesn't come. The foods fade, and the plate only has the line that asks them to call for help, with a way back to their words.
- **Both privacy pages are linked here.** Google [asks for it](https://support.google.com/cloud/answer/13464321) when it reviews the sign-in.
- **The two chat screens** under `invite/` only show how a link looks in a chat. Don't build them. The preview picture is 1200 × 630.
- **Write the page as one component** for a phone and a computer. The boards have a copy for each.

## Sign in

It doesn't use the table of food. The right page always has "Continue with Google", with who can see what they write and what we ask Google for below it. The rest depends on where they come from.

| They come from | Left | Right |
| --- | --- | --- |
| A trial | The entries they wrote | The badges that come along |
| Nowhere, straight to signing in | The cover of the diary, with foods to pick up and throw | A card standing up, with no name on it yet |
| The Food Almanac | The cover of the diary, with the stickers they have so far | "Keep your 4 stickers", and the same card without a name |

Someone without an invite reads "Sign-ups open later" instead.

## Today

- **The left page is today.** What you ate stands along the fold from morning to evening, with the sentences below. Point at a sentence and its meal gets bigger.
- **The right page is the badge this entry brought.** It stands up too, and the page turns butter after a right answer.
- **No badge left to bring:** the new food badge stands there with its small fact. Without one, it's the pencil outline of the next page in the book, with "Open that page" and "Not now".
- **Nothing written yet:** the foods of the example sentence stand there faintly.
- **The three trial entries** use this same page.
- **On a phone,** the question comes right under the sentence.
- **Nobody scrolls to see a badge arrive.** On a computer, the sentence, the badge and its question fit the window from 540 pixels high. The boards are 900 high, but a 13-inch laptop shows about 650. On a phone, the first sentence, its badge and the question fit one screen. After that, the page moves to the badge by itself.

**A day with many entries**

- Text never gets smaller than 26 px on a computer and 19 px on a phone. The page grows downwards instead.
- With more than eight entries, the last six show. "Show 8 earlier" opens the rest, and "Fold up the earlier ones" closes them again. The one they just wrote is never folded away.
- Standing foods shrink to 56% at the least. If they still don't fit, the earliest meals stop standing. The meal they are looking at always stays.

**The question from last week**

- "Keep it in Today" on Week puts it here until Sunday, and "Take it out" removes it. On a computer it sits at the top of the left page, on a phone under the box. Its words are wine.
- Only one thing is asked at a time. When a badge has a question, this one steps aside and comes back after the answer.

**When an entry sounds serious**

- The paper lies flat and nothing stands on it, for an emergency, for the messages about getting help, and while badges are stopped.
- 911 can be tapped to call.
- The messages about barely eating and about feeling dizzy have many words. They are set like a letter left in the book, not in the big type of an emergency.
- The boards only react to a few words, such as "barely ate" and "dizzy". On the site, [the AI decides](../architecture/ai.md#what-claude-hands-back).

## Past days

- They are a row of folds under the book, one for each day. On a phone they run down the end of the page.
- Tap one, and the paper turns to that day, with its sentences, foods and badges. The fold of the day you are on is wine. "Back to today" comes back.
- The three latest earlier days with entries are there at once. Right after signing in, the day with the newest entry is open.
- Folds aren't pulled by hand. An early version did that.

## Food Almanac

It looks like a pop-up book: what the text talks about stands on a few mats, and the words are below.

### The contents

- They are eight folds lying flat under the book, from Cover to Foods, A to Z, each in its own colour.
- Behind each fold stand two badges of that chapter, the coloured ones first and pencil outlines after them. Touch one and it jumps. Only Cover and Foods, A to Z can be empty, and then they show an empty circle.
- On a phone the folds run down the end of the page, with up to three stickers each. The chapter you are in isn't listed.

### Changing chapters

The paper turns fold by fold, and the chapters in between pass by with their colours and badges. A badge without a right answer goes by as a pencil outline. One chapter takes 0.64 seconds, and each one more adds 0.13.

### A section in three steps

| Step | What they do | Also |
| --- | --- | --- |
| Read | A few sentences at a time, with "Next". When the text reaches something, it stands up on its mat | Point at a sentence, and what it talks about stays up while the rest fades. Point at a thing, and its sentence lights up |
| Put it back | The mats are empty, and on a phone they are lower until something stands on them. The things wait in a row below. Drag one to its mat, or tap it and then the mat | At most eight things at a time. On the wrong mat it goes back to the row, and the sentence that talks about it is quoted below. "Skip to the question" leaves this step |
| One question | The blank of the section. The answers stand there as foods or cards. Tap one, or drag it into the blank | Foods only when all three answers have a drawing. Otherwise all three are cards |

- **A section opens at the first part of its text,** signed in or not. The three steps are always listed beside it, so one tap goes straight to the question.
- **Its badge is in the corner from the start,** as a pencil outline. Tapping the outline goes to the question. Once coloured in, tapping it plays the animation.
- **Every section has its own mats,** with their names on them. A word without a drawing is a small card with the word on it.
- ***Carbs become glucose* and *Insulin* are about an order.** Their mats say 1, 2 and 3, and putting things back means putting them in order.
- ***Big or small risk* has no foods.** It shows ten thousand people. Its second step is "Try it": light up one more person next to the two, and see how much fifty percent more is.
- **These steps have words of their own.** The names of the mats, the short words on cards, and the 2%, 4%, 18% and 30% to practise with in *% Daily Value* are in [each lesson](../content/sections/README.md#what-a-lesson-holds), because a dietitian has to read them too. Buttons and hints that every section shares are in the code of the page.
- **Putting back is practice.** Nothing is recorded, and it doesn't change the badge. Someone who leaves halfway through reading starts again at the first part.
- **After a right answer,** the page turns butter, the badge is coloured in, and then it acts by itself.
- **A finished section** keeps its whole text, its foods, the question in the margin, their own notes and the sources. "Put it back again" is only for fun, with no question after it.
- **The line about their own meal** is one quiet line under the text, in every section that has one, before and after the question. It isn't there while they put things back or answer. The light on the page is the hour of that meal.

### How the text moves

| Movement | Where | What happens |
| --- | --- | --- |
| The green rubs off | *Colours* | Green pencil covers the sentence about leafy greens, and the words under it are orange. When it's off, the greens stand up |

Two more come with Level 5. They are in [Movement](../architecture/movement.md).

- **The green stays off once it's rubbed off.** Remembering that in the browser is enough. After 60% the rest fades by itself, and "Colour it again" brings it back.
- **Scrolling comes first on a phone.** The green only covers that one sentence, and moving up or down still scrolls.
- **None of this happens while a question is open,** and none of it uses butter.

### Foods, A to Z

A food has no colour until they write it for the first time. The line for one they haven't written reads "A food gets its colour the first time you write it."

A food they wrote lists every section it turns up in, coloured ones first. The first three have their names. The others are only their badges, and pointing at one says its name.

On a computer, all 36 stand in three rows and never cover the title. In a low window they shrink to fit. Below 600 pixels high the title makes room for them, and the fold at the bottom still says which part of the book is open.

### Later: their own meals in the text

[Not in the first version](../product/food-almanac.md#later-told-with-your-own-meals). The boards for it are in [the list of pictures](screens/README.md#later).

- **A meal goes into the text.** Pick up a meal in the margin and the blanks make room. Drop it, and the text is about that meal. A tap does the same.
- **No new words.** A meal only fills blanks. What fits into which blank is in [What each blank takes](../content/food-almanac/blanks.md).
- **The margin holds up to three meals, the latest first.** One that is already in the text isn't shown, and one that was replaced goes back to the margin. Meals that don't fit simply aren't there, and nothing says that something is missing.
- **Only blanks that fit make room.** In *Iron*, tofu can take the place of lentils but not of beef.

## Chapter challenge

- The way in is on the opening of every chapter, from the first day, for anyone signed in. It goes away once the stamp is there, and "Take the challenge again" takes its place.
- The foods in a question stand up, and the choices are buttons.
- After four right answers, the whole page lies flat and turns butter, and the stamp is pressed on the right.
- Hold the stamp, then let go. From the keyboard, or with motion turned off, one press is enough for a full stamp.
- If they leave first, the stamp waits at the opening of the chapter. Once pressed, it stays there, and can be pressed again.

## Week

- One day is one fold, and what they ate stands along it.
- **Five versions:** an ordinary week, the example for someone signed out, a week with only two days written, their first week, and one with a newspaper clipping, from step 6 on.
- **The first week only shows what they wrote.** With nothing written, it's seven blank folds.
- The light follows the sun on this page, not the time of the last meal.

## Settings

- The edge of the diary's cover shows on the right, with the day it was begun.
- **While badges are stopped,** one more row comes first: "Badges, questions and reminders", then "Paused since January 7." and the button "Turn back on". It never says why they stopped.
- After they press it, the row says "Back on from your next entry.", and the button becomes "Undo".

## Tried, and not used

| Idea for the text | Why not |
| --- | --- |
| The sentence rises and falls with blood glucose | The two slopes in *Glycemic index* and the snail in *Eating foods together* already show it, and the words get cramped on a phone |
| A drop of oil makes the paper see-through | *Two kinds of vitamins* already has letters to drag into water or oil. The colour of oil is also close to butter |
| The text is laid out as a plate | *The plate picture* already has a plate to tap, and its three parts go back together after a right answer |
| Salt makes the letters thicker | *Sodium and potassium* already has a seesaw, and thick letters are hard to read |
