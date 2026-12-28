# Limits and costs

About US$22 a month, before tax.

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
| Entries for each person each day | No limit in v0. v1 sets one |
| Trial | 3 entries for each invite, and once the site is open to everyone, for each browser. `TRIAL_ENTRIES` changes it |
| Answering in the book | At most 20 new anonymous records a day for each IP address, so nobody can keep filling our database. This is a suggested number. `READERS_PER_ADDRESS` changes it |
| AI | At most US$10 a month, set at the provider. This is a suggested number |

After those 20, answers in the book work as before, but the stickers only stay in the browser. The server counts in memory, from midnight to midnight in UTC, and never writes an address down. One person can have billions of the newer addresses (IPv6), and all of them begin with the same half, so only that half counts. [Where the address comes from](deployment.md#what-the-browser-may-do).

When the money for the month is used up, the provider stops answering. Entries are still saved, marked as still being sorted, and sorted once it answers again. The emergency word list keeps working.
