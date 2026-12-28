# Telegram bot

A small page in Settings shows how to connect Telegram. It takes three steps, and after that logging is like texting a friend.

1. Tap “Connect Telegram”. The website makes a link that works once. Someone who hasn't ticked the two boxes for a first entry yet ticks them on this page, and only then does the button show.
2. On a phone, it opens Telegram. On a computer, scan the QR code.
3. Press Start, and the bot answers “Connected. What did you eat last?”

The link looks like `https://t.me/<bot>?start=<code>`, and [the code can be up to 64 characters](https://core.telegram.org/bots/features). It expires after ten minutes, and stops working once used.

**In the bot you can**

- Write what you ate, how you felt or something you heard. The bot answers with what it saved and the badge it brought.
- Answer questions with the buttons under a message.
- Use `/today`, `/badges`, `/week`, `/undo` and `/stop`. `/badges` sends a link to the cover of the Food Almanac.
- Turn on questions at mealtimes. If nothing is written 30 minutes after the time you usually have lunch, the bot asks “What did you have for lunch?” The times are set in Settings, and a meal you don't eat can be turned off there. More about them is below.
- Turn on questions after a meal. Two hours after the actual mealtime it asks “How did lunch sit?”, at most once per meal.
- Questions after a meal ignore the mealtimes you set, except to tell which meal it was. If a meal you added later is already more than two hours old, or it's past 10 in the evening, the bot doesn't ask, and doesn't make up for it the next day. More about them is below, too.
- Both kinds of questions are off by default. The bot asks once whether to turn them on.
- If you don't answer, it doesn't follow up. After three days without a word it stops by itself and says how to turn it back on. “I didn’t eat” is a fine answer. It gets no judgement and no push to eat.
- Someone without a connected account who finds the bot gets one reply, asking them to sign in on the website first.

**What it answers while connecting**

| When | The bot says |
| --- | --- |
| Someone presses Start under a link of ours, or once more in a chat that is connected | “Connected. What did you eat last?” |
| The chat isn't connected, whatever they write. The same for a link that was used, or is older than ten minutes | “This chat isn’t connected to a diary. Please sign in at bowlandpage.com first, then tap “Connect Telegram” in Settings. The link works once, for ten minutes.” |
| The chat is connected, and they come with a link of another diary | “This chat is connected to another diary. Send /stop first, then open the link again.” So nobody can move a friend's chat to a diary of their own by sending them a link |
| They send `/stop` | “Disconnected. Your diary stays at bowlandpage.com, and you can connect again in Settings.” |
| It sounds like an emergency, or like someone who doesn't want to live | The same [message](safety-messages.md) as on the website, whether or not they are connected |

A diary has one chat at a time. In a group the bot stays silent, because everyone there could read it.

**What it answers to an entry**

The same things as the page shows beside it, in the same words.

| When | The bot says |
| --- | --- |
| It is saved | “Saved.” If the entry is about another time, it says which one: “Saved to today, 8:00.” or “Saved to Saturday, December 26, 19:00.” |
| It brought something | The new food with its fact, the hidden badge, or a knowledge badge with its question, as below |
| It brought nothing new | “Nothing new in this one. Next in the book: …”, and a link to that page |
| Badges are stopped | Only “Saved.” |
| It takes longer than ten seconds | “Saved. Still sorting it out.” The rest follows in a second message |
| It isn't saved | The same as [in Today](entries.md#when-an-entry-is-something-unexpected). A page of the book comes as a link |
| Maybe they didn't eat it | “Not saved yet. Did you eat this?”, with the buttons “Yes, save it” and “No”. The answer takes the place of the question. After “No” it's “Not saved.” |
| It is a photo, a voice message or a sticker, even with words under it | “Words only for now.” |
| It is a command the bot doesn't know | “Not saved. That one was hard to read.” |
| It sounds serious | Only the [message](safety-messages.md) for that |

- When something isn't saved, or the answer comes late, it points at their message. They may have written more since then.
- An entry counts from when they sent it, even if it only reaches us hours later.
- Changing a message in Telegram doesn't change the diary. They edit an entry on the website.

**The question of a badge**

A knowledge badge comes as a picture of its outline, with everything the bot has to say about the entry below it. The question is last, and has a button for each choice.

> Saved.
>
> Iron<br>How oxygen gets a ride.
>
> Beef or lentils: the iron that’s easier to absorb is in the ____.

| When they press | What happens |
| --- | --- |
| A wrong choice | Its button goes, and the bot says why under the question. They can choose again right away |
| The right choice | The picture comes in colour. In place of the question stand the day, such as “Coloured in on Sunday, December 27.”, the lesson, and a link to the page of the book. The badge is in colour on the website too |
| Any choice, when they have coloured it in somewhere else | The same. A wrong one doesn't count any more |
| Any choice, but by now the entry is gone or brings another badge | “This question no longer counts, because you changed or deleted that entry.” |
| Any choice, while badges are stopped | “Badges, questions and reminders are paused. You can turn them back on in Settings.” The question waits for them |

- **Nobody can tap their own words in a chat.** So the question is the one of the book, and after one they left without the right answer, [a different one](badges.md#how-to-earn-a-knowledge-badge). Questions that have buttons on the website too are the same here: about a list of ingredients or a percentage they copied, and about something they heard.
- **There is no button to skip it.** Whoever presses nothing leaves the badge in pencil.

**What it answers to a command**

| They send | The bot says |
| --- | --- |
| `/today` | The day, and under it each entry of today with its time, whether it came from the chat or the website. When they don't all fit in one message, the latest ones and “The last 8 of 14:”. Then “The whole day:” and a link. Without an entry, “Nothing written today yet.” |
| `/badges` | “Your badges are on the cover of the Food Almanac:” and a link. While badges are stopped, “Badges, questions and reminders are paused. You can turn them back on in Settings.” |
| `/undo` | “Taken back: “beef and rice”.” It does the same as [“Undo” on the website](entries.md) |
| `/undo`, but there is no entry from today | “Nothing from today to take back. You can change an earlier day at bowlandpage.com.” |

- **`/undo` takes back the last thing they wrote,** in the chat or on the website, and doesn't ask first. It says what it was, so they can send it again. The next `/undo` takes back the one before.
- **Only from today.** As on the website, an earlier day doesn't change that quickly.
- `/week` is below, and `/stop` above.

**Questions at mealtimes**

Each meal has its own question: “What did you have for breakfast?”, “What did you have for lunch?” and “What did you have for dinner?” Below it is the button “I didn’t eat”. It comes 30 minutes after the time of that meal, and only once.

| It doesn't come | Because |
| --- | --- |
| When they have written anything since two hours before that time, in the chat or on the website | It was probably about this meal. [Week](week.md) finds the meal of an entry by the same two hours. Only “sleepy”, in answer to how lunch sat, says nothing about dinner |
| More than an hour late, for example after the server was down | It would ask about a meal that is long over |
| While an entry isn't sorted yet | There could be something serious in it |
| While badges are stopped, and for 24 hours after an entry about an emergency, not wanting to live or barely eating | The weekly summary waits then, too |

- **The answer is what they write next in the chat,** within two hours. A direct reply to the question counts later, too. An entry on the website is never an answer, because nobody sees the question there.
- **It stands at the time of that meal,** unless they name another one: “Saved to today, 12:00.”
- **Any answer is kept.** Claude reads the question along with it, so “nothing” makes sense. When it still can't tell what the words mean, they are saved as they are. Without a question it would be “Not saved.”
- **“I didn’t eat” as an answer, pressed or typed, never counts as barely eating,** because Claude doesn't read it. We save these words, and the message with the button becomes “What did you have for lunch?” and “Saved: “I didn’t eat”.”
- **After an answer without a meal,** the bot doesn't suggest what to read next.
- **The times, and which meals it asks about,** are on the Telegram page in Settings.

**Questions after a meal**

They are “How did breakfast sit?”, “How did lunch sit?” and “How did dinner sit?”, two hours after someone ate, and without a button. The meal is the one with the closest mealtime, if that is at most two hours away, as in [Week](week.md). The bot doesn't ask about a snack, and after two lunches in one day only about one of them.

| It doesn't come | Because |
| --- | --- |
| When they wrote about the meal more than two hours after it | It would come out of nowhere |
| After 10 in the evening, or before 7 | Like the weekly summary. It doesn't come the next day either |
| More than an hour late | As at mealtimes |
| When they have already written how that meal sat | They have said it |
| When anything sounded serious in the entry about it, or in one since then, such as being dizzy | They have said how they are, and got help with it |
| While an entry isn't sorted yet, while badges are stopped, and for 24 hours after an entry about an emergency, not wanting to live or barely eating | As at mealtimes |

- **What counts as the answer** is the same as at mealtimes, and any answer is kept.
- **It belongs to that meal,** even when they have eaten something since. It stands at the time they wrote it.
- **A meal in the answer is a new one.** “Heavy, then an apple” has an apple from now in it.

**Whether they want questions**

| When | The bot says |
| --- | --- |
| Once, after it has answered their first entry from the chat. Not if something serious is in it, and not if they changed these questions in Settings before | “Do you want questions from the bot? At mealtimes, it can ask what you had, if you haven’t written by then. Two hours after a meal, it can ask how it sat.”, with “At mealtimes”, “After a meal”, “Both” and “No” |
| “At mealtimes” | “From now on, the bot asks about breakfast at 8:30, lunch at 12:30 and dinner at 18:30, if you haven’t written by then.” Then “You can change that in Settings:” and a link |
| “After a meal” | “Two hours after a meal, the bot asks how it sat.” Then the same link |
| “Both” | Both, one below the other, and the link |
| “No” | “No questions, then. You can turn them on in Settings:” and a link |
| It has asked at mealtimes on three days, and they wrote nothing since, in the chat or on the website | “You haven’t written for three days, so the questions at mealtimes stop here. You can turn them back on with the button, or in Settings.”, with the button “Ask me again”. It comes in place of the next question |
| Any yes while badges are stopped | “Badges, questions and reminders are paused. You can turn them back on in Settings.” |
| “I didn’t eat” under a question from before they disconnected | “This question no longer counts.” |

- **The questions after a meal don't stop after three days.** Whoever writes nothing has no meal to ask about.
- **Whoever disconnects and comes back** starts without questions, and gets the offer once more.

**The weekly summary**

It comes by itself on Monday, between 7:00 and 10 in the evening where they are, and once only. `/week` brings the latest one at any time. Both have the words of [Week](week.md):

> December 21 to 27
>
> Eggs turned up on four days and leafy greens on three. Protein foods were there on six, grain foods on five, vegetables and fruits on three.
>
> To notice next week: You stayed full after three meals with beans or lentils. Does it happen again? From Tuesday’s burrito, Thursday’s curry and Saturday’s chili.
>
> The whole week: https://bowlandpage.com/week/2026-12-21

- **No message comes by itself** when [nothing in the week is counted](week.md#what-code-says-about-a-week): with only one or two days, in their first week, or with something serious in it. While an entry isn't sorted yet, the message waits for it.
- **None comes in a hard time** either: while badges are stopped, and for 24 hours after an entry about an emergency, not wanting to live or barely eating.
- **Someone who connects the bot during the week** gets the first one on the next Monday.
- **What changes after the message** is on the website, and in the answer to `/week`. The message isn't sent again.

| When they send `/week` | The bot says |
| --- | --- |
| The latest week has a summary | The same as on Monday |
| Nothing in it is counted, whatever the reason | The name of the week, and “No summary for this week. What you wrote is here:” with the link |
| Badges are stopped | “Badges, questions and reminders are paused. You can turn them back on in Settings.” |

**Tell people before they connect**

- On Mondays, the bot sends them the summary of their week.
- Chats with the bot aren't end-to-end encrypted, and [Telegram keeps the messages on its servers](https://telegram.org/privacy).
- They can disconnect on the website or by sending `/stop`. After that the bot stops writing, and the entries stay on the website.
