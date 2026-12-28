# Privacy and safety

A website that anyone can use needs four things that a site for one person doesn't: [accounts](home-and-sign-in.md#accounts), privacy, safety, and [limits](entries.md#limits). Unless something here says v1, v0 has to have it.

## Privacy

- What people ate and how they felt is handled as sensitive information. The sign-in page says who can see it: our server, hosted at DigitalOcean with its network going through Cloudflare, the AI provider, and Telegram if they connected it.
- No selling data, no ads, and no training models with it.
- One tap to export everything, and one tap to delete the account and every entry.
- v1 opens to Canada and the United States. Before that, someone who knows the privacy laws of both looks it over.
- The privacy notice about health data has its own page, linked from the home page and the sign-in page. It says what is collected, why, who sees it, and how to see and delete it. The short version for v0 is in [Privacy policy](privacy-policy.md), and a lawyer revises it for v1.
- Sending what they write to the AI provider needs its own tick. It can't be hidden in the terms of use.
- Deleting an account also deletes it from the backups and from the provider's records.
- Before v1, there are signed data-processing agreements with the AI, hosting and email providers.
- No third-party tracking code.
- [A written plan](../architecture/data-breach.md) says what happens after a data breach, and whom we tell by when. A lawyer reads it before v1.

## Safety

- The site says throughout that this is general knowledge, not medical advice. In v0, Home, Today and every page of the Food Almanac say “General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.”
- When someone mentions pregnancy, an allergy, diabetes, kidney disease, or medicine for blood sugar, blood pressure or blood clots, give only general knowledge and ask them to talk to a doctor or dietitian, with [this line](safety-messages.md#a-condition-or-a-medicine-they-mention). We remember what they mentioned. From then on, the questions of the sections it matters for are about the example and never about their own meals, and [the book doesn't quote their meals](food-almanac.md#the-margin) for those sections. Settings shows what we remember, and anything there can be deleted at any time.
- When someone writes that they don't want to live, tell them right away where they can talk to someone, at any hour. Like an emergency, it works without the AI and before the two ticks, and that entry brings no badge and no question. The exact words are in [Safety messages](safety-messages.md#not-wanting-to-live), and professionals write them for v1.
- When someone writes about barely eating, making themselves vomit, or making up for what they ate, stop the badges, lessons, questions, bot questions, weekly summary and email reminders. Give no food advice at all, and gently show where they can get help. v0 uses the exact words in [Safety messages](safety-messages.md), and professionals write them for v1. From the next day, the right side of Today is empty except for one line on how to turn things back on and a link to see the phone numbers again. Badges and reminders never come back by themselves. The person turns them on again in Settings. While it's stopped, past days stay closed, so that sentence isn't left in front of them. Week opens only when they tap it. It still shows what they wrote, but only lays flat the days they wrote on. It doesn't count days, ask questions, or show drawings of foods or badges.
- When someone writes about feeling dizzy or shaky, don't guess why. Show a short message about getting help. v0 uses the exact words on the same page, and professionals write this for v1 too.
- Before v1, a registered dietitian reviews every lesson, question and food fact.
