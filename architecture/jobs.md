# Background jobs

A small loop in the server looks at the database now and then, and does whatever is due. It runs in the same program as the page. We don't use swift-jobs.

| Job | When | Step |
| --- | --- | --- |
| Delete trials, sign-ins and one-time codes that ran out | Every hour, and when the server starts | 0 |
| Try again to sort an entry | After 15 seconds, 1 minute, 5 minutes and 30 minutes, then every hour. After 24 hours it stops and tells Zoe. Time in which the AI refuses everything doesn't count, because the month's budget is used up or the key is wrong. Sorting goes on once that is fixed | 1 |
| Look at what the AI cost | Once a day, for the day before. Tells Zoe when it was more than three times the dearest of the seven days before, and more than 10 cents. Not the average, because the summaries make every Monday dearer. The server looks every hour and when it starts, and marks the day, so she hears it once | 1 |
| Questions from the bot | Every 5 minutes, see who is due. If they still have an entry that isn't sorted, wait | 4 |
| Weekly summaries | Every 10 minutes, see for whom it's past 7:00 on Monday morning, and last week has no text of Claude or one that [isn't true any more](ai.md#the-weekly-summary). Not every hour, because each deploy starts the waiting again. If the server was down, nobody is missed. It asks about the same week at most once an hour, and stops after three texts that it threw away. While Claude doesn't answer, it goes on trying. The page doesn't wait for this job, because the facts of a week need no row. The message in Telegram comes with 5.4b | 5 |

## Two servers at once

During a deploy, the old and the new server run side by side for a short while. Before anything is sent to a person, the server first writes a row in `BotPrompt` or `WeeklySummary`. Only the server that got the row sends it, so nobody gets a message twice. The same row makes sure that only one of them asks Claude about a week. Cleaning up twice does no harm.
