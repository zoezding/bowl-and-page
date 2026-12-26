# Before v1

All of this has to be done before the site opens to everyone:

- A registered dietitian reviews every lesson, question and food fact.
- A lawyer who knows the privacy laws of Canada and the United States looks it over, and says whether Quebec can be included.
- Professionals write three kinds of messages: barely eating or vomiting, feeling dizzy or shaky, and emergencies. They also say whether it is right that badges stay off until the person turns them back on.
- Data-processing agreements are signed with the AI, hosting and email providers, and there is a written plan for telling people about a data breach.
- Ask for the country before the first entry, and open only to Canada and the United States.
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
| Which AI | Decided: Claude. Step 1 tests Haiku 5.5 with 50 sentences. If it isn't good enough, we use a larger Claude |
| Free or paid | Decided: v0 is free, with no limit on entries. v1 decides whether to charge |
| Meal plans in v0 | Decided: no. Maybe v1 or v2 |
| Photos in v0 | Decided: no. Maybe v1 or v2. A public site that accepts photos needs a lot more moderation |
| The name | Decided: Bowl & Page. We own bowlandpage.com, and check the trademark once before v1 |
| Quebec | Open until v1. Ask a lawyer first: it may require the site in French, and its privacy law is stricter |
| Food label sections for the United States | Open until v1. For now they say that they explain Canadian labels, and before v1 we decide whether to write a version for the United States |

## Still open

Zoe hasn't accepted these suggestions yet. The product pages keep the current wording.

| Where | Now | Suggested |
| --- | --- | --- |
| Third time lucky | The third try, without saying what counts as a try | Every choice counts as a try, so two wrong choices and then the right one find it. People can choose again right away, so hardly anyone would come back to one question three times |
| “20 more to learn from this bowl” | Doesn't say which badges count | Count only sections that are already on the site. When step 2 goes live, this bowl has 13 |
| Deleting an account | Backups and the provider's records are deleted too | It leaves the site at once, the backups within seven days, and usually the AI provider within 30 days. The [privacy policy](privacy-policy.md) already says this |

Four more were never formally accepted. The settled design already works that way, so the product pages do too: a section has three steps, the challenge is called Chapter challenge, past days are folds under the book, and reaching the question in a section is enough to find its badge.
