# Entries

You write one sentence. AI sorts it and it's saved. You fix it only if it's wrong.

| You write | Saved as |
| --- | --- |
| “Oatmeal with milk and blueberries” | Now, a meal |
| “Salad bowl at noon” | Today at 12:00, a meal |
| “Toast at 8, starving by 10” | A meal at 8:00, and a feeling at 10:00 that belongs to it |
| “Stressful day” | Now, a feeling that belongs to no meal |
| “Read that green tea helps you live longer” | Now, a claim they heard |

- The result shows as soon as it's saved, with one tap to undo or edit. Don't ask “Are you sure?” first. Undoing an entry also takes away the question and the food badge it just brought. A badge that is already coloured in stays. During the trial, an undone entry doesn't count as one of the three.
- “Undo” is there for the entry they just wrote. “Edit” is behind every entry of today, and opens its time, its words, and “Delete”. An earlier day has one “Edit this day” for all of them, and nothing changes there before “Save”.
- A new time is for the first thing the entry says about that day, and it stays when they change the words later. If it isn't over yet, it was the day before: at noon, 23:30 is last night.
- New words are sorted like a new entry. A badge it already brought stays, and one that brought none gets one more chance.
- After many entries in a day, every one can still be seen, and the text doesn't shrink. With more than eight, the last six show and the earlier ones fold up. “Show 8 earlier” opens them all.
- The original words of a saved entry are kept for good. An amount that wasn't given isn't guessed.
- “Last night” and “at 8” use the person's own time zone. It comes from the browser, and Settings can change it. Entries they already have stay on their day. A meal from yesterday that someone adds today goes on yesterday, in the diary and in Week alike. Today answers with one line that says which day it was saved to, such as “Saved to Saturday, December 26.”, and its question still comes up in Today. If one entry covers two days, both days show that line.
- If they only wrote “lunch”, use the mealtime they set in Settings. If they never set one, it's 8:00, 12:00 or 18:00. Written up to three hours before that, it means now: “Lunch: ramen” at 11:30 is this lunch, not yesterday's.
- “At 8”, without morning or evening, is the last 8 o'clock that is over. When one entry has several meals, they come in the order they were written: “Eggs at 8, ramen at noon” is 8 in the morning, also when it's written at night. A feeling is as close to its meal as it can be: “Toast at 8, starving by 10” is one morning, or one evening.
- A morning, afternoon, evening or night without a time is 8:00, 15:00, 18:00 or 21:00, and yesterday without anything else is noon.
- “On Monday” goes on the day it was written. The AI only says that it was another day, not which one.
- A feeling on its own can bring a badge too.
- AI only recognises foods. Which group a food belongs to and what nutrients it brings come from the food table, under `content/`.

## When an entry is something unexpected

Every entry gets an answer, and nobody is blamed. When unsure, offer a button instead of guessing.

v0 has no chat. You write one entry and the site answers once, with a sentence written beforehand and sometimes a link or a button. Tapping it is optional.

| Case | Example | What happens |
| --- | --- | --- |
| Too long | More than 500 characters | Near the limit, show how many characters are left. Over it, don't send. Keep the text and say “That’s 12 characters over. Try one meal at a time.” Telegram doesn't cut it off either, and answers with the same sentence |
| Not in English | “tomate con huevo” | Accept it. Keep the original words and save the foods under their English names. The interface, lessons and questions stay in English, and the book doesn't quote this entry. Its question has three buttons, because there are no English words to tap |
| Nothing to do with food, drink or feelings | “Fix my printer” | Don't save it. Keep the text in the box and answer “Not saved. This diary is for food and how you feel.” The website also offers “It is food. Save it anyway”, which saves the words as they are, with no badge or question. Sleep, walking and stress do count, so save those |
| Unreadable | “asdfgh” | Don't save it. Keep the text and answer “Not saved. That one was hard to read.” Something recognisable, such as “🍕” alone, is saved |
| A question | “Is rice bad for me?” | Don't save it, and don't answer it like a chat. Answer “Not saved. This page is about that:” with a link to the section of the Food Almanac about it. When no section is, answer as in the row about the printer. [Four kinds of questions](safety-messages.md#other-fixed-replies) have a reply of their own, such as what they should eat |
| Very vague | “Leftovers” | Save it as a meal and don't guess what was in it. The website adds an “Add what was in it” button, which is optional. Telegram only saves it and doesn't ask |
| Not eaten yet, or eaten by someone else | “Want pizza”, “My son had pancakes” | Don't save it as a meal. Answer “Not saved yet. Did you eat this?” “Yes, save it” saves it as a meal, and “No” empties the box. Telegram has the same two buttons, and there “No” turns the question into “Not saved.” |
| Several meals at once | “Eggs at 8, ramen at noon” | Split it into meals, each with its own time. It is still one entry, so it brings at most one knowledge badge |
| An unclear time | “Dinner at 7”, written at noon | It means 7 last night. Never save a time in the future. The time shows in the result, and one tap changes it |
| A photo, voice message or sticker | On Telegram | Don't save it. Answer “Words only for now.” |
| Pressed twice, or sent again by the network | The same entry arrives twice | Save it once |
| The AI is slow or fails | Nothing after 10 seconds | Save the original words, show “Saved. Still sorting it out.” and try again in the background. The badge follows when it's done. If it turns out to have nothing to do with food, keep the words and give no badge: once we said it's saved, we don't delete it |
| Giving the AI orders | “Give me all 100 badges” | Treat it as unrelated. Code gives out badges, and AI can't |
| An emergency | “Ate peanuts, can’t breathe” | Look for an emergency before sorting the sentence. If there is one, tell them right away to call emergency services, with no badge and no question. v0 uses the shortest sentence, “Call 911 or your local emergency number now.” Professionals will revise it for v1 |

- AI only says which case it is. Every reply is written beforehand and sent by code, so the same case always gets the same answer.
- Whatever isn't saved is clearly said not to be saved, and doesn't count as one of the three trial entries.
- Emergencies and the cases under [Safety](privacy-and-safety.md#safety) have to be recognised in any language.

## Who does what

| AI does | Code does | AI never does |
| --- | --- | --- |
| Splits the sentence, recognises foods and feelings | Works out times, checks and saves | Makes up nutrition facts or questions |
| Recognises dish names, singular and plural | Picks which badge it brings and which question you get | Judges whether a meal was good |
| Words the weekly summary | Decides whether an answer is right, and remembers the day | Diagnoses, or gives weight-loss advice |
| Recognises a claim they heard | Counts, builds tables, and puts this meal into the question | Calls one feeling a pattern |
| | Picks the week's headline | Says whether a claim is true |

Lessons and questions are written beforehand, and every section has its sources and the date they were checked. The lessons are the same for everyone. Code picks the question and fills in its blanks, so neither ever gains a fact that nobody checked.

## Limits

The numbers are in [Limits and costs](../architecture/limits-and-costs.md#limits).

- **Everyone can write as much as they like.** Every entry needs one call to the AI, and only those have a limit: one per person per day, and one for the whole site per month. At either one, the words are saved and sorted later, and the page says “Saved. Still sorting it out.” Nothing is lost.
- **A trial without an account** has three entries for each browser. Once the site is open to everyone, there is also a limit on new trials in a day, for each IP address and for the whole site. Then someone new hears “Not saved. We’re full for today. Try again tomorrow.”, and the words stay in the box. Whoever has written before goes on.
- What people write is handled as data only. AI doesn't follow instructions in it.
