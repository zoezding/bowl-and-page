# Privacy policy

The home page and the sign-in page have two links, Privacy policy and Your health data. They open the two pages below.

Since 29 December 2026, the site [without the diary](../architecture/deployment.md#without-a-server) has only one page, in `content/pages/privacy-of-the-book.html`, because it keeps nothing about anyone.

This is the short version for v0. It follows how the site is built, and a lawyer hasn't written or checked it. A lawyer revises it before v1.

The words below are for the finished v0. The site shows the ones in [`content/pages/`](../content/pages), which only say what is true when the first friend writes. **A task that keeps something new, or shows it to someone new, adds its sentence there in the same pull request.** Such a sentence never comes later than what it is about.

---

## Page 1: Privacy policy

Bowl & Page is a food diary that teaches you nutrition. It’s run by Zoe, one person in Canada, and for now it’s a small test with friends. You need to be 18 or older to use it.

**What we keep**

- What you write: meals, how you felt, things you heard about food, and notes in the margins. Also whether an entry came from our Telegram bot, and which meal it had asked you about. If you edit an entry, we keep what it said at first, too. Deleting the entry deletes both.
- If Zoe invited you: your name, the line she wrote for you and up to four foods she picked. Anyone who has your invite link can see these.
- What we work out from it: the foods in each meal, the pages of the book that fit it, your badges, your answers and your weekly summary. A few badges are for what you do here, such as reading a week to its end. Of your answers in the Food Almanac, only which badges you coloured in, and on which day. For a chapter challenge, its questions, which of your answers were right, and how you pressed its stamp.
- The foods you mark “I don’t eat this”, and which week’s question you keep in Today.
- Health details you mention: pregnancy, an allergy, diabetes, kidney disease, or medicine for blood sugar, blood pressure or blood clots. We note these so some questions stick to general examples. You can see and delete them in Settings.
- Whether an entry sounded serious, such as barely eating. Then we show where to get help, and may stop badges, questions and reminders.
- Your Google email address and account ID. We don’t ask Google for anything else.
- Your time zone, your usual meal times, and whether you get the email on Mondays. If you do, also when you turned it on and when we sent each one.
- Your Telegram chat number, whether our bot asks you at mealtimes or after a meal, and what it has asked you. We keep these only if you connect Telegram, and until you disconnect it. The number of a message there, until our bot has answered it, and of your last /undo. Also whether you put away the line in Today that suggests it. Your IP address, for a day at most, to prevent abuse.

**What we use it for**

To run your diary, and nothing else. We don’t sell it, show ads, use tracking tools, or use it to train AI.

**Who else sees it**

| Who | What they get | Why |
| --- | --- | --- |
| DigitalOcean | Everything above, on a server and database in Toronto | It hosts the site |
| Cloudflare | Whatever passes between you and the site | DigitalOcean uses its network to deliver the site |
| Anthropic, which makes Claude | Each entry you write, but not your email, your account or your earlier entries. When you answer our bot, also which meal it asked about. Once a week, a short list from your week: on how many days some foods turned up, and what you called some of those meals | Claude sorts entries into meals and feelings, and writes your weekly summary |
| Google | That you signed in to Bowl & Page | Sign-in |
| Telegram | Your name, in the message that Zoe gets when you start. If you connect our bot, also what you and it send each other, such as the summary of your week. These chats aren’t end-to-end encrypted | It carries these messages |
| Resend | Your email address and the email on Mondays, if you turn it on. The email says that your week is ready, and nothing about what’s in it | It sends our emails |
| Zoe | Could see entries while fixing a problem, and doesn’t read them otherwise. She gets one Telegram message with your name when you start: when you write your first entry, or tick the two boxes to connect our bot. It doesn’t say what you wrote. Once a week she looks at food words our list doesn’t know yet and how often each one came up, without names or the rest of the entry | Zoe runs the server |

Some of these companies may handle data outside Canada, including in the US. We’d also share information if the law required it.

**How long we keep it**

- If you haven’t signed in, seven days from your first entry, or from your first badge if you only read the Food Almanac. Your invite stays, so your link still works.
- If you have, until you delete it. Deleted entries and accounts leave the site right away, and leave our backups within seven more days.
- Anthropic [usually deletes entries within 30 days](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data). It can keep them longer if they’re flagged as breaking its rules, or if the law requires it.
- Telegram keeps its own copy of your chat. You can delete that in Telegram.
- Resend keeps the emails it sent [for 30 days](https://resend.com/pricing).

**What you can do**

- Fix or delete any entry.
- Download everything in Settings.
- Disconnect Telegram in Settings, or send /stop to the bot.
- Stop the email on Mondays in Settings, or with the link in it.
- Delete your account and all your records in Settings.
- Ask us anything at privacy@bowlandpage.com. We’ll answer within 30 days. If you’re not happy with the answer, you can contact the [Privacy Commissioner of Canada](https://www.priv.gc.ca/en/).

**Cookies**

We use cookies only to remember your invite, to sign you in and to keep your diary and your badges open for you. Your browser also holds a half-written entry so it isn’t lost, the page to go back to after you sign in, and badges we don’t keep for you. Cloudflare adds a cookie of its own, to tell people from robots. It ends 30 minutes after your last visit, and [doesn’t follow you](https://developers.cloudflare.com/fundamentals/reference/policies-compliances/cloudflare-cookies/) to other sites. That’s all.

**If something goes wrong or changes**

If your information is ever exposed, we’ll email you what happened and what you can do. If we don’t have your email address yet, Zoe will tell you. If we change this page in a way that matters, we’ll tell you on the site first.

---

## Page 2: Your health data

What you eat and how you feel can say a lot about your health, so we treat all of it as health data.

**What counts**

Your meals and feelings, your notes in the margins, foods you don’t eat, any condition or medicine you mention, and what we work out from them, such as badges and weekly summaries.

**Where it comes from**

Only from you, on this site or through our Telegram bot.

**Why we collect it**

To keep your diary, choose what to teach you next, write your weekly summary, and show ways to get help when an entry sounds serious.

**Who gets it**

DigitalOcean stores it. It passes through Cloudflare’s network on the way there. Anthropic’s Claude reads each entry to sort it. Telegram carries what you write to our bot and what it sends you, such as your weekly summary, if you connect it. Resend sends the email on Mondays, if you turn it on. That one only says that your week is ready. Nobody else gets it, and we never sell it.

**Your say**

- We ask before your first entry goes to the AI. If you don’t agree, you can still read the whole book.
- You can see your data, download it and delete it in Settings.
- You can change your mind. The diary can’t sort new entries without the AI, so taking back your agreement means you stop adding entries, or delete your account.
- Questions go to privacy@bowlandpage.com, and we’ll answer within 30 days.

---

## Before the first invite

Zoe has to:

- [ ] Set up privacy@bowlandpage.com and forward it to her own mailbox. If she uses another address, both pages change.
- [ ] Read the three promises made in her name: she doesn't normally read what friends write, she answers within 30 days, and she tells people if their data is exposed.
- [x] Say whether the pages should name her as Zoe. They do.
- [ ] Check both pages against the finished site.
