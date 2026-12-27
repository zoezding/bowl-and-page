# Limits and costs

About US$21 a month, before tax.

| What | A month | How we got there |
| --- | --- | --- |
| Server, 512 MB of memory | [US$5](https://docs.digitalocean.com/products/app-platform/details/pricing/) | If that's too little, 1 GB is US$10 |
| Managed PostgreSQL, 1 GB of memory | [US$15.15](https://www.digitalocean.com/pricing/managed-databases) | The smallest one |
| AI | About US$1 | An estimate: 20 friends with 5 entries a day each, and the weekly summaries. Claude [remembers the instructions for an hour](ai.md#choosing-the-model), so most entries cost US$0.0002 |
| GitHub | 0 | The free plan is enough |

## Limits

All of them are settings, so changing one needs no new code.

| What | How much |
| --- | --- |
| Length of an entry | 500 characters |
| Entries for each person each day | No limit in v0. v1 sets one |
| Trial | 3 entries for each invite. `TRIAL_ENTRIES` changes it |
| Reading and answering without an invite | At most 20 new anonymous records a day for each IP address, so nobody can keep filling our database. This is a suggested number |
| AI | At most US$10 a month, set at the provider. This is a suggested number |

When the money for the month is used up, the provider stops answering. Entries are still saved, marked as still being sorted, and sorted once it answers again. The emergency word list keeps working.
