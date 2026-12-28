# Before v1

All of this has to be done before the site opens to everyone:

- A registered dietitian reviews every lesson, question, food fact and made-up headline.
- A lawyer who knows the privacy laws of Canada and the United States looks it over, and says whether Quebec can be included. They also say whether [the email on Mondays](week.md#the-email-on-mondays) needs a postal address in it, as [ads by email do in the United States](https://www.ftc.gov/business-guidance/resources/can-spam-act-compliance-guide-business).
- Professionals write four kinds of messages: not wanting to live, barely eating or vomiting, feeling dizzy or shaky, and emergencies. They also read the words that bring up the first and the last. They also say whether it is right that badges stay off until the person turns them back on.
- Data-processing agreements are signed with the AI, hosting and email providers, and a lawyer has read [the plan for a data breach](../architecture/data-breach.md) and answered its questions.
- Ask for the country before the first entry, and open only to Canada and the United States. This is built, and starts on the day the site opens.
- Decide what people in the United States see in the sections about food labels.
- Check the trademark of Bowl & Page.
- Decide whether it is free or paid.
- Pass Google's sign-in review, then remove the invite links.

## Decided, and left for v1

| Question | Where it stands |
| --- | --- |
| Front end | Decided: React and TypeScript |
| Cloud provider | Decided: DigitalOcean, with the server and the database in Toronto |
| Who reviews the lessons | Someone will for v1. It is in the list above |
| Which AI | Decided on 27 December: Claude Haiku 5.5, as it is. It missed nothing serious in [our test](../architecture/ai.md#choosing-the-model). It gets other things wrong, and we accept that |
| Free or paid | Decided: v0 is free. v1 decides whether to charge |
| Limits | Decided on 28 December: Claude costs at most US$5 a month, and reads at most 30 entries of one person in a day. [All of them](../architecture/limits-and-costs.md#limits) |
| Lessons told with your own meals in v0 | Decided on 26 December: no. Everyone reads the same book, and a line in the margin says when they last had something it is about. [Maybe later](food-almanac.md#later-told-with-your-own-meals) |
| Meal plans in v0 | Decided: no. Maybe v1 or v2 |
| Photos in v0 | Decided: no. Maybe v1 or v2. A public site that accepts photos needs a lot more moderation |
| The name | Decided: Bowl & Page. We own bowlandpage.com, and check the trademark once before v1 |
| Search engines | Decided on 28 December: not yet. The site can open to everyone without them, and every page asks them to leave it out. The pages are ready, and [one setting](../architecture/front-end.md#without-javascript) lets them in later |
| Quebec | Open until v1. Ask a lawyer first: it may require the site in French, and its privacy law is stricter |
| Food label sections for the United States | Open until v1. For now they say that they explain Canadian labels, and before v1 we decide whether to write a version for the United States |

## Still open

Zoe hasn't accepted these suggestions yet. The product pages keep the current wording.

| Where | Now | Suggested |
| --- | --- | --- |
| Third time lucky | The third try, without saying what counts as a try | Every choice counts as a try, so two wrong choices and then the right one find it. People can choose again right away, so hardly anyone would come back to one question three times. The site counts this way until she decides |
| Deleting an account | Backups and the provider's records are deleted too | It leaves the site at once, the backups within seven days, and usually the AI provider within 30 days. The [privacy policy](privacy-policy.md) already says this |
| The money for Claude | Entries and weekly summaries share the US$5 of a month. With about 100 people who write every week, the summaries alone use most of it, and then entries wait too | Summaries stop at US$4, so the rest is for entries. A week without one has our own sentences, but an entry that waits brings no badge |
| Food that was out all night, and they already ate it | The [message](safety-messages.md#cooked-food-left-out-overnight-not-eaten-yet) only says “Please don’t eat it” | A second message for when they did: what to look out for, and when to see a doctor. Also in 1.7 |

Two more were never formally accepted. The settled design already works that way, so the product pages do too: the challenge is called Chapter challenge, and past days are folds under the book.
