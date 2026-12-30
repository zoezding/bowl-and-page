# Limits and costs

The live site is free since 29 December 2026, [without a server](deployment.md#without-a-server). With the diary, it is about US$22 a month, before tax.

| What | A month | How we got there |
| --- | --- | --- |
| Server, 512 MB of memory | [US$5](https://docs.digitalocean.com/products/app-platform/details/pricing/) | If that's too little, 1 GB is US$10 |
| Managed PostgreSQL, 1 GB of memory | [US$15.15](https://www.digitalocean.com/pricing/managed-databases) | The smallest one |
| AI | About US$2 | An estimate: 20 friends with 5 entries a day each. Claude [remembers the instructions for an hour](ai.md#choosing-the-model), so most entries cost US$0.0002. A [weekly summary](ai.md#the-weekly-summary) costs about a cent, so those of 20 friends are about US$1 |
| GitHub | 0 | The free plan is enough |
| Resend, for the email on Mondays | 0 | [100 a day are free](https://resend.com/pricing), and all of ours go out on one day. Once more than 100 people want it, the next plan is US$20. Until then, whoever comes after the 100th may get none that week, and Zoe hears about it |

## Limits

All of them are settings, so changing one needs no new code.

| What | How much |
| --- | --- |
| Length of an entry | 500 characters |
| What Claude reads of one person in a day | 30. An entry counts once, and so does each change of its words. `READINGS_PER_PERSON` changes it |
| What Claude costs in a month | US$5 for the whole site. `CLAUDE_DOLLARS_PER_MONTH` changes it |
| Trial | 3 entries for each invite, and once the site is open to everyone, for each browser. `TRIAL_ENTRIES` changes it |
| New trials in a day | 20 for each IP address, and 200 on the whole site. They only count once the site is open to everyone. `TRIALS_PER_ADDRESS` and `TRIALS_PER_DAY` change them |
| Answering in the book | At most 20 new anonymous records a day for each IP address, so nobody can keep filling our database. This is a suggested number. `READERS_PER_ADDRESS` changes it |
| The limit at Anthropic | US$10 a month, set in the Claude Console. It is only there in case our own fails, so it stays higher |

After those 20, answers in the book work as before, but the stickers only stay in the browser. The server counts in memory, from midnight to midnight in UTC, and never writes an address down. One person can have billions of the newer addresses (IPv6), and all of them begin with the same half, so only that half counts. [Where the address comes from](deployment.md#what-the-browser-may-do).

**New trials are counted the same way,** by address and all together. Whoever comes too late hears “Not saved. We’re full for today. Try again tomorrow.”, and the words stay in the box. They aren't saved like other words, because each new trial fills the database a little, and a program could make thousands.

**What Claude reads of someone** is also counted in memory, from midnight to midnight in UTC. After those 30, their entries are saved and wait. At midnight, Claude goes on with the oldest. When Claude doesn't answer and the server tries again, that isn't another reading. A restart starts all of these counts over. The money for the month is the one that has to hold, and it is in the database.

**When the money for the month is used up,** we stop asking Claude. Zoe hears about it once. Entries are saved, marked as still being sorted, and sorted by themselves when the next month begins in UTC, or as soon as she raises the limit. Weeks have our own sentences. The emergency word list keeps working. US$5 are about 25,000 entries, or 500 weekly summaries.
