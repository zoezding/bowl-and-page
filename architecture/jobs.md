# Background jobs

A small loop in the server looks at the database now and then, and does whatever is due. It runs in the same program as the page. We don't use swift-jobs.

| Job | When | Step |
| --- | --- | --- |
| Delete trials, sign-ins and one-time codes that ran out | Every hour, and when the server starts | 0 |
| Try again to sort an entry | After 15 seconds, 1 minute, 5 minutes and 30 minutes, then every hour. After 24 hours it stops and tells Zoe. Time in which the AI refuses everything doesn't count, because the limit at Anthropic is reached or the key is wrong. Sorting goes on once that is fixed. While [our own limit for the month](limits-and-costs.md#limits) is reached, it doesn't try at all | 1 |
| Say in Telegram what came of an entry | Every 5 seconds, for entries that were sorted at least 5 seconds ago while the bot hasn't said so. Claude took long, or the server stopped in between | 4 |
| Look at what the AI cost | Once a day, for the day before. Tells Zoe when it was more than three times the dearest of the seven days before, and more than 10 cents. Not the average, because the summaries make every Monday dearer. The server looks every hour and when it starts, and marks the day, so she hears it once | 1 |
| Questions about meals | Every 5 minutes, see whose mealtime was half an hour ago, and who ate two hours ago. While they have an entry that isn't sorted, it waits. An hour later it's too late for this meal. [All the rules](../product/telegram.md) | 4 |
| Claude words last week | Every 10 minutes, see for whom it's past 7:00 on Monday morning, and last week has no text of Claude or one that [isn't true any more](ai.md#the-weekly-summary). Not every hour, because each deploy starts the waiting again. If the server was down, nobody is missed. It asks about the same week at most once an hour, and stops after three texts that it threw away. While Claude doesn't answer, it goes on trying. Once the money for the month is used up, it doesn't ask. The page doesn't wait for this job, because the facts of a week need no row | 5 |
| The summary in Telegram | Right after that, for the same person, so it has Claude's words when there are any. Only on Monday between 7:00 and 22:00, and [not in every week](../product/telegram.md). It doesn't wait for a Claude that doesn't answer | 5 |
| [The email on Mondays](../product/week.md#the-email-on-mondays) | Right after that, in the same hours, for whoever wants it. When Resend is busy or doesn't answer, it tries again ten minutes later. Also when the key is wrong or the emails of the day are used up, and then Zoe hears about it. An email that Resend calls wrong isn't sent again | 7 |

## Two servers at once

During a deploy, the old and the new server run side by side for a short while. Before anything is sent to a person, the server first writes a row in `BotPrompt`, or `sent_at` or `emailed_at` in `WeeklySummary`. Only the server that got the row sends it, so nobody gets a message twice. An email also carries [a key](https://resend.com/docs/dashboard/emails/idempotency-keys) that Resend remembers for 24 hours. So it can go out again when we don't know whether it arrived, and still comes once. Before the message that the questions at mealtimes stop, it turns them off, for the same reason. For what came of an entry, it takes [the number of their message](data.md#the-bot-in-telegram) out of the entry instead. The same row makes sure that only one of them asks Claude about a week. Cleaning up twice does no harm.
