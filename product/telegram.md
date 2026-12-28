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
- Turn on questions at mealtimes, and say when you usually have breakfast, lunch and dinner. A meal you don't eat can be turned off. If nothing is written 30 minutes after the time you set, the bot asks “What did you have for lunch?” If you already wrote it, it doesn't ask.
- Turn on questions after a meal. Two hours after the actual mealtime it asks “How did lunch sit?”, at most once per meal.
- Questions after a meal ignore the mealtimes you set. If a meal you added later is already more than two hours old, or it's past 10 in the evening, the bot doesn't ask, and doesn't make up for it the next day.
- Both kinds of questions are off by default. Once connected, the bot asks once whether to turn them on.
- If you don't answer, it doesn't follow up. After three days without an answer it stops by itself and says how to turn it back on. “I didn't eat” is a fine answer. It gets no judgement and no push to eat.
- Someone without a connected account who finds the bot gets one reply, asking them to sign in on the website first.

**What it answers while connecting**

| When | The bot says |
| --- | --- |
| Someone presses Start under a link of ours, or once more in a chat that is connected | “Connected. What did you eat last?” |
| The chat isn't connected, whatever they write. The same for a link that was used, or is older than ten minutes | “This chat isn’t connected to a diary. Please sign in at bowlandpage.com first, then tap “Connect Telegram” in Settings. The link works once, for ten minutes.” |
| The chat is connected, and they come with a link of another diary | “This chat is connected to another diary. Send /stop first, then open the link again.” So nobody can move a friend's chat to a diary of their own by sending them a link |
| They send `/stop` | “Disconnected. Your diary stays at bowlandpage.com, and you can connect again in Settings.” |
| They write anything else, until [the bot can save it](../architecture/build-order.md) | “Not saved. The bot can’t write things down yet, so please use bowlandpage.com for now.” |
| It sounds like an emergency, or like someone who doesn't want to live | The same [message](safety-messages.md) as on the website, whether or not they are connected |

A diary has one chat at a time. In a group the bot stays silent, because everyone there could read it.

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
