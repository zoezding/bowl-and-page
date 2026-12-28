# Background jobs

A small loop in the server looks at the database now and then, and does whatever is due. It runs in the same program as the page. We don't use swift-jobs.

| Job | When | Step |
| --- | --- | --- |
| Delete trials, sign-ins and one-time codes that ran out | Every hour, and when the server starts | 0 |
| Try again to sort an entry | After 15 seconds, 1 minute, 5 minutes and 30 minutes, then every hour. After 24 hours it stops and tells Zoe. Time in which the AI refuses everything doesn't count, because the month's budget is used up or the key is wrong. Sorting goes on once that is fixed | 1 |
| Say in Telegram what came of an entry | Every 5 seconds, for entries that were sorted at least 5 seconds ago while the bot hasn't said so. Claude took long, or the server stopped in between | 4 |
| Look at what the AI cost | Once a day, for the day before. Tells Zoe when it was more than three times the average of the seven days before, and more than 10 cents. The server looks every hour and when it starts, and marks the day, so she hears it once | 1 |
| Questions from the bot | Every 5 minutes, see who is due. If they still have an entry that isn't sorted, wait | 4 |
| Weekly summaries | Every hour, see for whom it's past 7:00 on Monday morning, and last week's text or message isn't made yet. If the server was down for an hour, nobody is missed. The page doesn't wait for this job, because the facts of a week need no row | 5, from 5.3 or 5.4b on |

## Two servers at once

During a deploy, the old and the new server run side by side for a short while. Before anything is sent to a person, the server first writes a row in `BotPrompt` or `WeeklySummary`. Only the server that got the row sends it, so nobody gets a message twice. For what came of an entry, it takes [the number of their message](data.md#the-bot-in-telegram) out of the entry instead. Cleaning up twice does no harm.
