# The path of an entry

What happens after someone writes a sentence. We save their words first and ask the AI second, so nothing is lost when the AI is down.

```mermaid
flowchart TD
    receive["<b>A sentence arrives</b><br/>It has an id, so sending it again saves it once"]
    urgent["<b>Look for an emergency</b><br/>Code checks a word list and doesn't wait for the AI"]
    save["<b>Save the words</b><br/>Marked as still being sorted"]
    ai["<b>Ask Claude to sort it</b><br/>For at most 10 seconds"]
    check["<b>Check what Claude hands back</b><br/>Is the shape right, and are the words really in the sentence?"]
    kind["<b>See which case it is</b><br/>An ordinary entry goes on"]
    badge["<b>Pick a badge and a question</b><br/>With nothing left to colour in, give one of the other replies in order"]
    done["<b>Save it all together and answer</b><br/>Meals, feelings and badges are saved all at once, or not at all"]

    receive --> urgent --> save --> ai --> check --> kind --> badge --> done

    urgent -- "Emergency" --> call["Tell them right away to call for help.<br/>No badge, no question"]
    ai -- "Slow, failed,<br/>or at a limit" --> later["Answer “Saved. Still sorting it out.”<br/>and try again in the background"]
    kind -- "Unrelated, gibberish,<br/>a question or not eaten" --> drop["Delete the words,<br/>and say clearly that nothing was saved"]
    kind -- "Vomiting on purpose,<br/>barely eating and the like" --> care["Stop badges and reminders,<br/>and show where to get help"]

    style done stroke-width:3px
```

The order of the other replies is in [Badges](../product/badges.md#when-there-is-no-new-badge). Every case, with its example and its answer, is in [Entries](../product/entries.md#when-an-entry-is-something-unexpected).

## Rules

- **The same entry always has the same id.** The page makes a UUID for each one. For one from Telegram, the server makes it from the person and the `update_id`. The database refuses a second one, so pressing twice saves one entry.
- **The `Entry` table is the queue.** The page, Telegram and the background loop all call the same `processEntry(id)`. It claims the entry before it works on it, so nothing is sorted twice and no badge is given twice. The loop looks for entries that are due every 5 seconds, and leaves a new one to its own request for the first two. A claim holds for 90 seconds. If the server stops in the middle, the loop starts over after that, and an answer that still comes for the old claim changes nothing.
- **There are two limits on asking Claude,** [one for each person and one for the month](limits-and-costs.md#limits). At either one, the entry is saved and waits, and the page says “Saved. Still sorting it out.” For the month, nobody claims an entry any more. For a person, everything of theirs that waits gets the next midnight in UTC as its time, so it doesn't stand in front of what others wrote.
- **Saved or not is decided once.** Only the request someone waits for can delete an entry. Once it has answered that the words are saved, they stay, even when Claude finds later that they have nothing to do with food. The loop never deletes. Whatever sounds serious stays too.
- **An entry sent again takes over.** The browser got no answer the first time, so the new request sorts the entry again and the old one no longer counts. That costs one more question to Claude. A message that Telegram sends again doesn't take over, because what the bot says about the first one arrives in the same chat.
- **An edited entry goes back into the queue.** Until Claude is done with the new words, the old result stands, and an answer about the old words changes nothing. It is never deleted, whatever Claude finds. A new time alone doesn't need Claude.
- **After “Yes, save it”,** Claude reads the words with “I ate this.” under them, because the words alone don't say so. The diary keeps only what they wrote.
- **We look for an emergency twice.** First code checks an English word list, which also works when the AI is down. For other languages we rely on the AI, in the field [`safety`](ai.md#what-claude-hands-back). On the home page, nothing may be sent before the two ticks, so the browser first checks the same English list itself. Then nothing is saved, and the words stay in the box. After the ticks, an emergency entry is saved like any other, and the message never waits for that, nor for Claude.
- **The same goes for someone who doesn't want to live.** Claude looks for it in every language. The two lists are `content/emergency.json` and `content/crisis.json`. The page and the server read the same files, so both notice the same sentences. False alarms are the price: "passed out on the couch" brings the message too. Only what people write in a food diary all the time is left out, such as "I want to diet", which has "want to die" in it. It stands under `butNot` in the same files.
- **A day follows the person's time zone and changes at midnight.** The limit of three new food badges a day counts the day something was written, not the day it was eaten. The diary and Week do the opposite: they use the day it was eaten. An entry that isn't sorted yet sits on the day it was written.
- **The food that comes first decides, on the server and in the page.** `FoodTable.swift` picks the [new food](../product/badge-rules.md#food-badges) an entry brings. At the table, `sentence.ts` picks the food whose card stays, before anything is sent. Both go by the same rule, so change both. The page knows foods by their words only, so for one it doesn't know, the card can still ask about another.
- **One person's badges are given one at a time.** Picking a badge and saving it happen in one transaction, which first locks that person's row in `User`. `UserBadge` can hold only one row for each person and badge. Even if the page and Telegram each send an entry at the same moment, they don't bring the same new badge twice.
- **A late answer.** After 10 seconds we answer the person. The call to the AI isn't cancelled, and may take up to 30 seconds. The page asks every 3 seconds for at most a minute. After that, the result shows the next time they open the site. In Telegram, the bot sends it as a second message, and [a job](jobs.md) looks for those.

When and how often we try again is in [Background jobs](jobs.md).
