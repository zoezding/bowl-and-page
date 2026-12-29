# Design handoff

What a picture can't show: what happens when you touch something, how many there can be, how fast it moves, and what to do at the edges.

The [pictures](screens/README.md) show the layout, and the [boards](canvas/README.md) hold the code they were drawn with. What people can do is in [`product/`](../product/overview.md). If it disagrees with this page, the product pages are right. How each movement is built is in [Movement](../architecture/movement.md).

## Everywhere

- **The name is Bowl & Page,** on Home, on Sign in and at the top of every page. Always with &, never with "and".
- **There are four tabs:** Today, Almanac, Week and Settings. The current one is wine. Signed out, there are Almanac, Week and Sign in.
- **GitHub's mark is in the top right corner,** after the tabs, on every page. It opens the repo in a new tab, and is wine when you point at it.
- **"How it was made" is the last link at the bottom of Home.** It opens Zoe's article about building the site, on zoeding.com, in a new tab.
- **Today and the Food Almanac are one pop-up book.** What you ate stands up from the paper, and the words are below it. Settings and the Telegram page use the same folded paper.
- **Plates belong to the signed-out home page, and nowhere else.** The one exception is the badge and the animation of *The plate picture*, because that section is about the plate in Canada's Food Guide.
- **Whatever you can drag also has a button or a tap,** and works from the keyboard.
- **If someone turned motion off, show the end at once.** That includes the name tag, turning paper, the foods that stand up and the stamp.
- **Leave the moment after writing a meal alone.** The sentence appears, the outline flies out, the question comes. Zoe settled it as it is, so its layout, words and order stay, whatever changes around it.

### Changing tabs

The site is one long sheet of paper, with the tabs beside each other in their order. Our name and the tabs stay where they are, and the paper under them turns fold by fold. It takes as long as [changing chapters](#changing-chapters). A tab in between goes by as an empty page with its name.

- **On a phone, a finger turns the page.** The page follows the finger. Let go after a third of the way, or with a quick flick, and it turns. Otherwise it goes back. While the finger holds it, the next page only has its name.
- **What can be dragged keeps the finger for itself,** such as a sticker, a food or the stamp. So does a field to write in, and a row that scrolls sideways. Within 24 pixels of the edge the finger belongs to the browser, which goes back.
- **Whoever holds still first** wants to select a word, so the page stays.
- **"Step back"** is beside our name on a computer, for whoever has a diary. It shows all pages as one folded sheet, with their names below. Click one to open it. "Back to the page" or Escape goes back. A page nobody has opened since the site was opened is still empty.

### When to use which colour

The colours and what they mean are in the [design guide](README.md#colours), and their values in [`palette.css`](palette.css).

- **Butter only comes with a right answer.** The page with the badge turns butter, and the word they just learned gets butter pencil strokes in the sentence. An open question doesn't get it, and neither does a new food badge. The only other butter is one fold in the contents.
- **Ink wash is only for main buttons.** Covers are light paper, for the diary and the Food Almanac alike, and body text is near-black.
- **While a question is open,** the hint is wine, and words that can't be tapped turn grey.
- **On the folds of past days,** badges are grey until you touch them. The stickers in the contents of the Food Almanac are always in colour.
- **Green and orange pencil** only appear in one sentence of *Colours*. They count as a drawing.

## Home

- **After the first entry,** Home turns into the first page of the diary, as in `today/trial-first`.
- **The edge of the plate holds up to five foods.** More than that only go into the sentence. Without a name tag, the first three stand where it would be. When a long sentence pushes the title up to them, the title is in front.
- **Light and shadows follow the last meal,** and the visitor's own time when there is none. The boards are fixed at noon and at night.
- **Until the site is open to everyone,** tapping a food without an invite puts one small fact on the plate, as in `no-invite-food`. After that everyone sees `day`, and the food goes into their sentence.
- **When the page opens, nobody is in the box yet.** On a computer, "Sit down" puts a friend there. On a phone nothing does, because the keyboard would cover half of the foods.
- **"Week" is at the top of Home on a computer only.** On a phone there is no room for it beside GitHub's mark. On every other page it is one of the tabs.
- **Words that have nothing to do with food:** the big words on the plate become "Not saved.", with "It is food. Save it anyway" below.
- **An emergency:** the slip with the two ticks doesn't come. The foods fade, and the plate only has the line that asks them to call for help, with a way back to their words.
- **Both privacy pages are linked here.** Google [asks for it](https://support.google.com/cloud/answer/13464321) when it reviews the sign-in.
- **The two chat screens** under `invite/` only show how a link looks in a chat. Don't build them. The preview picture is 1200 × 630.
- **Write the page as one component** for a phone and a computer. The boards have a copy for each.

## Sign in

It doesn't use the table of food. The right page always has "Continue with Google", with who can see what they write and what we ask Google for below it. The rest depends on where they come from.

| They come from | Left | Right |
| --- | --- | --- |
| A trial | The entries they wrote. With several days, the last one | The badges that come along |
| Nowhere, straight to signing in | The cover of the diary, with foods to pick up and throw | A card standing up, with no name on it yet |
| The Food Almanac | The cover of the diary, with the stickers they have so far | "Keep your 4 stickers", and the same card without a name |

- **Until the site is open to everyone,** someone without an invite may still have a diary, so they get the button too. In place of "If you're new, this makes your account", they read "No account yet? Sign-ups open later."
- **No badge to bring along:** the card without a name stands there too.
- **After something serious,** the paper lies flat here as well, and nothing stands on it.
- **Right after the first time they sign in,** Today shows all badges that came along, until they write, open one or turn the page. Someone whose diary was there before sees the usual page.

## Today

- **The left page is today.** What you ate stands along the fold from morning to evening, with the sentences below. Point at a sentence and its meal gets bigger.
- **The right page is the badge this entry brought.** It stands up too, and the page turns butter after a right answer.
- **No badge left to bring:** the new food badge stands there with its small fact, or else a hidden badge with what it was for. Without either, it's the pencil outline of the next page in the book, with "Open that page" and "Not now".
- **Nothing written yet:** the foods of the example sentence stand there faintly.
- **The name tag** is on the first day with an entry, once they are signed in. Without an entry, that is today. A tap opens it, another one closes it.
- **The three trial entries** use this same page.
- **“Undo” and “Edit”** are behind the entry they just wrote, and only “Edit” behind the others. It opens in the place of the sentence, like one line of “Edit this day” in the pictures.
- **An entry about another day,** such as last night's dinner, stands here this once, below the others, with “Saved to Saturday, December 26.” under it. After that it's only on its own day.
- **On a phone,** the question comes right under the sentence. One with three buttons stays under its badge, and the page moves there by itself.
- **The question has a line where the answer goes,** and then says “Tap it.” The pictures still say “One word in your sentence …”, and the lessons are written with the line. Changed on 27 December 2026.
- **Nobody scrolls to see a badge arrive.** On a computer, the sentence, the badge and its question fit the window from 540 pixels high. The boards are 900 high, but a 13-inch laptop shows about 650. On a phone, the first sentence, its badge and the question fit one screen. After that, the page moves to the badge by itself.

**A day with many entries**

- The longer the day, the smaller its words, but never smaller than 26 px on a computer and 19 px on a phone. The page grows downwards instead.
- With more than eight entries, the last six show. "Show 8 earlier" opens the rest, and "Fold up the earlier ones" closes them again. The one they just wrote is never folded away.
- Standing foods shrink to 56% at the least, which leaves room for eight. If there are more, the earliest meals stop standing. The meal they are looking at always stays.

**The question from last week**

- "Keep it in Today" on Week puts it here until Sunday, and "Take it out" removes it. On a computer it sits at the top of the left page, on a phone under the box. Its words are wine.
- In a low window it's smaller, so it stays above the foods. In a window between 861 and 1100 pixels wide, there is no room beside the day. There it's under the box too, and the book grows with it.
- Only one thing is asked at a time. When a badge has a question, this one steps aside and comes back after the answer.

**When an entry sounds serious**

- The paper lies flat and nothing stands on it, the name tag included, for an emergency, for the messages about getting help, and while badges are stopped.
- 911 can be tapped to call.
- The messages about barely eating and about feeling dizzy have many words. They are set like a letter left in the book, not in the big type of an emergency.
- The boards only react to a few words, such as "barely ate" and "dizzy". On the site, [the AI decides](../architecture/ai.md#what-claude-hands-back).

## Past days

- They are a row of folds under the book, one for each day. On a phone they run down the end of the page.
- Tap one, and the paper turns to that day, with its sentences, foods and badges. The fold of the day you are on is wine. "Back to today" comes back.
- The three latest earlier days with entries are there at once. Right after signing in, the day with the newest entry is open. So it is for someone on trial who has nothing left to write.
- The badges of that day stand side by side, each with its name. A tap brings back the question of one. With more than four, there is no room for names.
- **Where to get help comes first here, too.** It stays on the right page whichever day is open, and comes up when someone changes an earlier day into something serious. Meanwhile the folds wait behind “Open the last few days”, and no badges stand on them.
- Folds aren't pulled by hand. An early version did that.
- A day that is further back opens from its address. Its fold joins the row on the left while it is open.
- **"Edit this day"** opens every entry on it at once, each with its time, its words and Delete. Nothing changes before Save, so Delete only takes a line out of the form. With all of them out, it says "Everything on this day will be deleted when you save."

## Food Almanac

It looks like a pop-up book: what the text talks about stands on a few mats, and the words are below.

### The contents

They are one strip of paper, folded once for each part of the book: Food Almanac on the cover's paper, six chapters and Foods, A to Z, each in its own colour. The open chapter unfolds, and its pages lie on a lighter shade of the same colour, right under its name.

- **On a computer** the strip stands on the left, as high as the page. It is a fifth of the window wide, between 240 and 292 pixels. It never scrolls: the closed chapters share the height that is left.
- **On a phone** a bar in the chapter's colour stays at the top, with its number, its name and "Contents". Tap it, and the whole strip unfolds over the page, as in `food-almanac/contents`. The strip is also at the end of every page.
- **Where you are:** a white slip under the name of the open page. On the opening of a chapter, the cover and Foods, A to Z, the name itself is wine.
- **Stickers** are small and only the coloured ones show, never outlines. A page has its own at the end of its line. A closed chapter shows its first two, the cover the latest two, and Foods, A to Z the first two foods they wrote. Point at a fold and they hop.

It moves in four ways.

| Movement | What happens |
| --- | --- |
| A chapter opens | Its pages unfold one after another like a letter, every other one the other way. The chapter that was open folds up at the same speed, so the names around them hardly move. 0.62 seconds |
| Another page of the same chapter | The white slip slides to its name and overshoots a little. 0.42 seconds |
| A right answer, on a computer | 0.6 seconds after the last stroke of the pencil, a copy of the badge peels off its page. It flies to its line in an arc, gets smaller on the way and lands as its sticker. 0.85 seconds. Then the badge on the page starts to act |
| "Contents" on a phone | The strip drops down fold by fold, 0.05 seconds apart |

### The cover

The whole page beside the contents is the cover, one sheet without a fold. On a phone it fills the first screen, and the top of the contents shows under it.

- **At the top left** is the title, and under it how many stickers there are. When a meal brought a question that is still open, a link under that says "Still waiting: Taking a dish apart". Without a single sticker and with nothing waiting, the first page to read stands there with its button. Once all 47 are coloured in, a link there says "Save the finished book as a PDF". No picture shows it, nor [the book on paper](../product/food-almanac.md#the-finished-book-on-paper).
- **The pile** takes about the lower half. With a few stickers they are up to 150 pixels wide, and with 100 they are about 64. On a phone they go down to 36.
- **Tap a sticker,** and it glides to the top right and lies on the left edge of a white slip. Its date is pressed on when it is there. The slip has the name, one line, the meal that brought it, and "Open its page". Their words are cut off after four lines. For a food it is "Look it up in Foods", and for a hidden badge "Put it back". A hidden badge has no date and no meal.
- **It falls back** when they tap anywhere else, press Escape, tap another one, or drag it away.
- **The slip is over the pile, and the lifted sticker is over the slip.** On a small phone the pile can reach under the slip, but never over its button.
- **The line about signing in** is under the cover on the right, and on a phone between the cover and the contents.

| Idea for the cover | Why not |
| --- | --- |
| A page beside the cover, with one badge large on it and its button | It was on the site. It looked like the page of a section but had no lesson, and it squeezed the stickers into half of the window. Changed on 27 December 2026 |

### Changing chapters

The contents stay where they are, and the paper turns behind them. It turns fold by fold, and the chapters in between pass by with their colours and badges. A badge without a right answer goes by as a pencil outline. One chapter takes 0.64 seconds, and each one more adds 0.13.

### A section: the lesson and its badge

Two pages side by side, folded at three fifths of the width, like Today. On a phone the right page is a second sheet right under the first.

| Page | What is on it | What you can do |
| --- | --- | --- |
| Left | The name, the one line under it, everything the text talks about on its mats, and the whole text. All of it is there when the page opens, and the things stand up one after another | Point at a sentence, and what it talks about stays up while the rest fades. Point at a thing, and its sentence lights up |
| Right | The badge as a pencil outline, the question with its blank, and the answers | Tap an answer, or drag it into the blank |

- **The left page never changes because of an answer.** Only "Put them back yourself" and the green in *Colours* change it, and both are up to the reader.
- **A wrong answer** gets a wine line through it, and the hint takes the place of "Tap the answer, or drag it into the line."
- **A right answer** fills the blank, and the other answers go. The pencil colours the badge in right where it stood, and butter spreads over the right page only. After the date, a copy of it flies to the contents, and then the badge opens into its moving picture. The words under it glide down to make room.
- **The moving picture is on a card of its own,** with its words under the picture. The card stands on the edge of the table, partly over the wall and partly over the butter, so its words always lie on one colour. It is as high as its longest words from the start, so nothing under it moves while it plays. In a low window the picture gets smaller, never the words.
- **There is no Stop.** While it plays, only a small × is on the corner of the card. At the end "Start over" stands after the last words, as a link in the text. If they touch the picture first, "Show me" stands there and lets it go on.
- **"Answer again"** is a link beside "Next page". The answers come back, the page is paper again, and the badge keeps its colour and its date. The line under the answers says "Coloured in on January 11. Answer again, or turn the page." After a second right answer it says "Right again." The pencil doesn't draw and nothing flies, but the butter spreads and the badge acts
- **The answers are foods only when all of them have a drawing.** Otherwise all of them are cards.
- **On a phone** the big badge only comes in after a right answer, above the question, so that the question stays right under the text. Until then the outline is in the corner of the lesson, and tapping it goes down to the question.
- **Every section has its own mats,** with their names on them. A word without a drawing is a small card with the word on it. When there is a lot on the mats, everything gets smaller until it fits above the text, in one row or two.
- **A finished section** keeps the whole lesson on the left. On the right are the badge with its date, the question to think about, their own notes, "Next page" and "Answer again". Tapping the badge plays its picture again. Without a diary there are no notes, so the question is open right away. The box for the notes grows with the words, and scrolls when the page is full.
- **The line about their own meal** is one quiet line under the text, in every section that has one, before and after the answer. It isn't there while they put things back. The light on the page is the hour of that meal. Its quote is a link to that day. In a small window the line is one row, because the foods need the room, and *Kinds of studies* has none there.

### The last page

- It has no board in the canvas. It was tried out in code, and Zoe said yes to that.
- The bowl stands on the fold, in front of the wall. With each tap the wall gets lower and the words move up, so the new paragraph always comes in at about the same height. When the bowl has landed, there is no wall any more, and the page is flat paper.
- "Tap the bowl." stands where the next paragraph will be. After the first tap, "Show me" stands there.
- The bowl lands right behind the last letter and is still a bowl for a moment, as high as a line. Then it shrinks into the full stop.

### Put them back yourself

- It is one line under the text, beside "Sources". The mats empty, and on a phone they get lower until something stands on them. The things wait where the text was. The question stays where it is.
- Drag one to its mat, or tap it and then the mat. At most eight things at a time.
- On the wrong mat it goes back to the row, and the sentence that talks about it is quoted.
- "Back to the text" is there the whole time, and turns into the main button once everything is back.
- ***Carbs become glucose* and *Insulin* are about an order.** Their mats say 1, 2 and 3, and the line says "Put them in order yourself".
- ***Big or small risk* has no foods.** It shows ten thousand people, two of them large. "Try it yourself": light up one more next to the two, and see how much fifty percent more is. Pointing at the sentence with 3 in 10,000 shows the three as well.
- **Putting back is practice.** Nothing is recorded, and it doesn't change the badge.
- **Some words are in the lesson files.** The names of the mats, the short words on cards, and the 2%, 4%, 18% and 30% to practise with in *% Daily Value* are in [each lesson](../content/sections/README.md#what-a-lesson-holds), because a dietitian has to read them too. Buttons and hints that every section shares are in the code of the page.

### How the text moves

| Movement | Where | What happens |
| --- | --- | --- |
| The green rubs off | *Colours* | Green pencil covers the sentence about leafy greens, and the words under it are orange. When it's off, the greens stand up |

Two more come with Level 5. They are in [Movement](../architecture/movement.md).

- **The green stays off once it's rubbed off.** Remembering that in the browser is enough. After 60% the rest fades by itself, and "Colour it again" brings it back.
- **Scrolling comes first on a phone.** The green only covers that one sentence, and moving up or down still scrolls.
- **None of it uses butter,** and none of it touches the question on the right.

### Foods, A to Z

A food has no colour until they write it for the first time. The line for one they haven't written reads "A food gets its colour the first time you write it."

A food they wrote lists every section it turns up in, coloured ones first. The first three have their names. The others are only their badges, and pointing at one says its name.

It opens with only the foods they wrote. "21 more you haven't written yet" shows all 36, and then the same link says "Only mine". On a computer it is on the line of the title, on a phone under the words.

On a computer, up to 24 foods stand in rows of eight. More than that are smaller, in rows of twelve, or of nine in a narrow window. The last row is at the foot of the wall, and none of them cover the title. In a low window they shrink to fit, and the words under them scroll. Below 600 pixels high the title makes room for them, and the contents still say which part of the book is open.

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
- After a wrong answer, the right choice turns light butter, theirs is crossed out and the others fade. The margin says which page of the book it is in.
- With fewer than four right, the paper keeps its fold. A dashed circle shows where the stamp would go: "Three of five. Not this time."

## Week

- One day is one fold, and what they ate stands along it. A day without an entry is narrow, and one with two feelings, or with three entries, is wider. In a week with only one or two days, those get more room and bigger foods.
- **Five versions:** an ordinary week, the example for someone signed out, a week with only two days written, their first week, and one with a newspaper clipping, from step 6 on.
- **The first week only shows what they wrote.** With nothing written, it's seven blank folds.
- The light follows the sun on this page, not the time of the last meal. The shadows of the foods turn with it.
- **What is tapped stands, and the rest lies down.** The words of the other entries turn grey. Until someone taps a time, the sun is grey as well.
- **"Earlier weeks" opens a list,** the newest first. There is no picture of it. A press outside or Escape closes it.
- **"Save as PDF" lists this week and each day with an entry.** The picture has "One day" instead, but nothing to choose the day with. On a phone it is at the end of the page.
- **Feelings are slips of paper on the wall,** two a day at most. In a narrow fold the second one is lower. On a phone they are all there, each under its entry.
- **At most three badges on a day,** the last ones. They turn to colour when you point at the day. A phone shows all of them under "Coloured in this week", in colour. In a window narrower than 1200 pixels they are at the foot of the fold, because they would cover the day.
- **Four tabs don't fit beside our name on a phone,** so they are below it, across the whole width.
- **The clipping is the last thing on the page.** On a phone it comes after "Coloured in this week". After a tap the answer takes the place of the button.

## Settings

- The edge of the diary's cover shows on the right, with the day it was begun.
- **While badges are stopped,** one more row comes first: "Badges, questions and reminders", then "Paused since January 7." and the button "Turn back on". It never says why they stopped.
- After they press it, the row says "Back on from your next entry.", and the button becomes "Undo".
- **When a change doesn't work,** a line at the foot of the window says so, wherever on the page they are.
- **"Export" gives two things.** The button gives a file with every record. A link in the text above it, "save it as a PDF", opens the whole diary as pages to print.
- **Three rows aren't in the pictures.** "What we remember" is only there when we do, with "Forget" behind each. "Email on Mondays" says "On." or "Off." first, and its button turns that around. Behind the link in the email is a page with only words and one button. "Mealtimes" has three times. It stays here now that there is a page for Telegram, because the site goes by them for everyone. Whoever wants questions at mealtimes can change the same times on that page.

## Connecting Telegram

- **The page notices by itself** when they press Start, within three seconds, and says "Connected".
- **A code on the screen always works,** because the page gets a new one before the old one runs out. "Make a new link" does the same at once.
- **Someone who hasn't written anything yet** finds the slip with the two ticks where the code will be.
- **On a phone, "What you can send" comes below the crease,** and "Before you connect" too.
- **"What you can send"** has words and the five commands.
- **The three meals only show while "Ask me at mealtimes" is on.** Each has its time and a tick of its own. The ticks don't count for "Ask me after I eat". The line about three days shows while either of the two is on.
- **While badges are stopped,** a line with a link to Settings stands in the place of the questions.
- **"See it connected"** is only for the board.
- **The line in Today isn't in the pictures.** It stands under the box: "You can also log by texting our Telegram bot.", then "Set it up" and "Not now".

## Tried, and not used

| Idea for the contents | Why not |
| --- | --- |
| Eight folds lying under the book, and the pages of a chapter as small badges beside its name | It was on the site. Nobody could tell from a row of small circles that a chapter has eight pages, or which one was which. Changed on 27 December 2026 |
| The pages of a chapter as index tabs along the top edge, and a chapter that opens with a list of them | The chapters stayed under the book, so the contents were in two places |
| The fold of a chapter opens into a row of its pages, above the row of chapters | Two rows of folds took the height that a section needs |

| Idea for the right page | Why not |
| --- | --- |
| The words of the moving picture right on the page, with a Stop button beside them | It was on the site. Long words ran from the grey wall into the butter, and the × already closes the picture. Changed on 27 December 2026 |
| A finished page with only the date and "Next page" | Half of it was empty, and there was no way to try the question again |

| Idea for the text | Why not |
| --- | --- |
| A section in three steps, Read, Put it back and One question, with the text a few sentences at a time and a Next | Too much to press, and the text was gone when the question came. It was built and tried on the site, and changed on 26 December 2026 |
| The sentence rises and falls with blood glucose | The two slopes in *Glycemic index* and the snail in *Eating foods together* already show it, and the words get cramped on a phone |
| A drop of oil makes the paper see-through | *Two kinds of vitamins* already has letters to drag into water or oil. The colour of oil is also close to butter |
| The text is laid out as a plate | *The plate picture* already has a plate to tap, and its three parts go back together after a right answer |
| Salt makes the letters thicker | *Sodium and potassium* already has a seesaw, and thick letters are hard to read |
