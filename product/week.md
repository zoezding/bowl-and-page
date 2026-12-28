# The weekly summary

One every Monday morning, looking back at what you ate, how you felt and what you learned last week. You read it on the website, and it also [arrives in Telegram](telegram.md) if you connected it. [An email](#the-email-on-mondays) can tell you that it's ready.

1. **The week as a grid.** Seven days are seven folds of paper, with that day's foods standing on them. Move the sun to see mornings, middays and evenings, or [tap a food](#looking-at-one-thing). Saved as a PDF it is [a table](#saved-as-a-pdf).
2. **Food groups that came up.** Only which ones were common and which were rare. Never too much or too little.
3. **Feelings you wrote.** In your own words, with the meal they followed.
4. **Badges coloured in this week.**
5. **One thing to notice next week.** It is a question, not a goal, such as “You stayed full after three meals with beans or lentils. Does it happen again?” Tapping [“Keep it in Today”](#the-question-in-today) keeps the question in Today until Sunday, and you can take it away at any time.
6. **[One made-up food headline.](#one-made-up-headline)** It says it's made up, and it is there to practise reading the news.

## What code says about a week

Code works it out from the entries each time someone opens the week. So an entry they undo or correct changes it at once.

- **A week goes from Monday to Sunday,** where they are. An entry is on the day it is about, so last night's dinner is on Sunday, also when they write about it on Monday.
- **What turned up.** “Beans and lentils turned up on four days and bread on three. Grain foods were there on six, protein foods on five, vegetables and fruits on three.” It counts days, and not how often or how much. Up to two foods are named, if they were there on at least three days, and then the food groups, the most common first. A group that didn't turn up isn't mentioned.
- **Drinks, sauces and sweets are never counted.** “Chips turned up on five days” would sound like a judgement. They still stand on the page.
- **The question** has one of two patterns behind it. The first one comes first, and without either there is no question.
  - They were still full two hours or more after at least three meals with the same food. Only a food with a lot of protein, fat or fibre counts here. “You stayed full after three meals with beans or lentils. Does it happen again?”
  - They wrote about breakfast on at least three mornings, and all of those had the same food, or one of the same two. “Every breakfast you wrote down had bread or oats. How do you feel by mid-morning?” Breakfast is what they ate between 4 and 11. Whoever mentioned diabetes or medicine for blood sugar isn't asked this.
- **All meals behind the question are listed:** “From Tuesday’s burrito, Thursday’s curry and Saturday’s chili.” It leaves out what [the book never quotes](food-almanac.md#the-margin).
- **No question is about** being hungry or tired, or an upset stomach. Next to a food, it would sound like a diagnosis.
- **One or two days:** “Two days on this page. That’s not enough to look for a pattern, so here is what you wrote.”
- **Until their first Monday,** the page shows the week that goes on, and nothing is counted. Before the first entry it says “Nothing on this page yet. Meals land here as you write them.” After it, “One day on this page so far. That’s not enough to look for a pattern, so here is what you wrote.” From the third day on, it says nothing.
- **Nothing is counted or asked** about a week with an emergency, not wanting to live or barely eating in it, or with an entry that isn't sorted yet. It only shows what they wrote.
- **While badges are stopped,** the days have nothing but words: no foods, no feelings and no badges.

## In Claude's words

From 7:00 on Monday, what turned up last week can be in Claude's words, such as “Eggs found their way into the week on four days, as in Wednesday’s steak and eggs, and leafy greens on three.” [Code checks each of them](../architecture/ai.md#the-weekly-summary).

- **It says the same as our own sentences,** and it can also quote some of their meals. It never judges, compares or asks something.
- **Our own sentences show** until there is a text, when Claude wrote something wrong, and as soon as an entry changes what is true. Nobody has to wait, and nothing says which of the two it is.
- **After a change, last week gets a new text** within the hour. An earlier week keeps our own sentences.
- **The question for next week stays in our words.** Today shows it too, and Claude could turn it into advice.
- **Only for someone with an account,** like Week itself. In a week where nothing is counted, and while badges are stopped, Claude isn't asked.

## Looking at one thing

- **Tap a food, or one of the words with dots under them,** and only that food stands, on every day that had it. The words of the other entries fade. A line says which days those are: “Eggs on Monday, Wednesday, Thursday and Saturday.” Tap it again, or “See the whole week”, and everything is back.
- **Move the sun, or tap a time,** and only what they ate then stands. Mornings are from 4 to 11, middays until 16, and evenings after that. “Three evenings: Tuesday, Wednesday and Thursday.”
- **“See those meals”** under the question does the same with the food it asks about, and “See those mornings” with the mornings.
- **Someone can only look at one thing in a week that is counted.** With one or two days, in the first week, or with something serious in it, the foods just stand there.
- **Four foods stand on a day,** one of each meal first. The others are only in the words.

## The question in Today

- **It hangs there on a slip of paper** until their Sunday is over: the question, “Here until Sunday.” and “Take it out”. Week says “It’s in Today until Sunday.” in place of the button.
- **Only last week's question can be kept.** The one of an earlier week was about a week that is over.
- **Only one thing is asked at a time.** While a badge has a question, the slip isn't there. It comes back after the answer, or when they skip it.
- **It isn't there** on an earlier day, in a hard time, or while badges are stopped.
- **We keep which week it is, and not the words.** Code works the question out each time, as in Week. So when they undo or correct an entry it needs, it's gone in Today too.

## One made-up headline

A week ends with a clipping, such as “Radishes cut the risk by a quarter”. Above it stands “Made up for practice”, and under it a button with one question, “From what, to what?”

- **A tap shows what the headline leaves out,** then an accurate way to put it, and a link to the section of the book about this question. The first time, it also brings the hidden badge Headline hunter.
- **There are 12 of them,** [in the Food Almanac](../content/food-almanac/5-weigh-the-evidence.md#one-headline-a-week). Each week has its own and keeps it, so everyone sees the same one, and an earlier week looks as it did. After 12 weeks they start again.
- **It only comes with a week that has something to say.** With one or two days, in their first week, with something serious in the week, and while badges are stopped, there is none.
- It isn't in the PDF, nor in the example for someone signed out.

## Saved as a PDF

- **A week is a table,** with the seven days across and breakfast, lunch, dinner and snacks down. A meal is in the row of the closest mealtime, if that is at most two hours away. Anything else they ate is a snack. Settings has the mealtimes.
- **An entry about two meals is in both rows,** or it would look as if they skipped one.
- **What isn't a meal has one more row,** “Also written”: a feeling on its own, something they read, or an entry that isn't sorted yet. The row is only there when something is in it.
- **It says what they wrote and when, and nothing else.** It has no badges, no counts and no question, because a dietitian or a doctor reads it.
- **While badges are stopped,** a week is a list of its days. In a table, the empty rows would show which meals are missing.
- **Everything** is one week after another, the first one first.

## Rules

- No calories, no scores, no comparison with last week or with other people.
- To name a pattern, there must be at least three meals behind it, and they are listed.
- With fewer than three days written, only list the entries and name no pattern.
- It can be exported as a PDF of a day, a week or everything, for you to send to a dietitian or doctor. A day or a week is exported in Week, and everything in Settings.

## The email on Mondays

It is off until someone turns it on in Settings, and goes to the address of their Google account.

> **Subject:** Your week is ready to read
>
> Your week from December 21 to 27 is ready to read:
> https://bowlandpage.com/week/2026-12-21
>
> You turned on this email in Settings. This link stops it:
> https://bowlandpage.com/emails/stop/7k2q9mxw4hptc3vd

- **It says nothing about what they ate or felt,** because more people can see an email than the diary.
- **It comes when the [summary in Telegram](telegram.md) does:** once, on Monday between 7:00 and 10 in the evening where they are. Whoever turns it on during that time gets the one of last week.
- **Not in every week.** None comes when the week has no summary, while badges are stopped, and for 24 hours after an entry about an emergency, not wanting to live or barely eating.
- **Anyone can stop it without signing in.** The last link opens a page with one button, “Stop this email”. Opening the page isn't enough, because some mail programs open every link to check it. In many of them, “Unsubscribe” does the same.
- **The link in an old email goes on working,** however often they turn the email off and on.
- **An answer to it** goes to privacy@bowlandpage.com.
