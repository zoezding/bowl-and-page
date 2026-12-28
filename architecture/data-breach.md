# If data gets out

What Zoe does when someone could see something that isn't theirs, from top to bottom. A lawyer reads this page before the site opens to everyone, and answers [the questions at the end](#questions-for-the-lawyer).

## What counts

- **Someone could open what isn't theirs:** an entry, a feeling, a chat or an email address. A bug that shows one person the diary of another counts as much as a break-in, and one person as much as a thousand.
- **A key of ours got out,** such as the password of the database, and we can't show that nobody used it.
- **Data is gone,** and no backup brings it back.
- **One of [the companies we use](../product/privacy-policy.md)** tells us that something happened there.

We hear about it from the [test bot](deployment.md#hearing-about-errors), from one of these companies, or from someone who writes to privacy@bowlandpage.com.

## In the first hour

1. **Write down the time,** who noticed it, and what they saw. Every date below counts from here.
2. **Close the hole.** If a diary may still be open to others, take the site offline: in App Platform, under Settings, press "Archive". That [stops the server and shows another page in its place](https://docs.digitalocean.com/products/app-platform/how-to/archive-restore/). The database stays as it is, and "Restore" brings the site back.
3. **Save the traces.** DigitalOcean [doesn't promise to keep our log](https://docs.digitalocean.com/products/app-platform/how-to/view-logs/), so copy it first. Then its [security history](https://docs.digitalocean.com/platform/teams/how-to/view-security-history/), and the security log at GitHub. They go into a folder of Zoe's, and never into this repo.
4. **Change what got out:**

| What got out | What to do |
| --- | --- |
| The password of the database | In DigitalOcean, open the database, then ["Users & Databases" and "Reset password"](https://docs.digitalocean.com/products/databases/postgresql/how-to/manage-users-and-databases/). Deploy again, and look whether `/health` answers |
| The key for Claude, Google or Resend | Delete it where it came from. Then make a new one, and put it into App Platform. Until then, entries wait, nobody can sign in, or no email goes out. Nothing gets lost |
| The token of a bot | Write `/revoke` to @BotFather, and put the new one into App Platform. The server does the rest when it starts |
| What keeps someone signed in | Delete their rows in `sessions`, or all rows to sign out everyone. Whoever has an account signs in again, and loses nothing. Whoever was only trying it out can’t get back to their entries, which would go after seven days anyway |
| Zoe's account at DigitalOcean, GitHub, Cloudflare or Google | Change its password and sign out every other device. Then do everything in this table, because such an account leads to all of it |

## On the first day

- **Find out whose things it was.** Our log has [the time and the shape of each address, and never who asked](deployment.md#hearing-about-errors). So it can say how long something was open, and hardly ever whose diary it was. Whoever we can't rule out counts.
- **Write down which kind of things it was,** and from when to when.
- **Nothing anyone wrote goes into an email or a report.** How many people and which kind of things is enough.

## Whom we tell, and by when

Everyone it could be about, every time. The [privacy policy](../product/privacy-policy.md) promises that, and we don't decide for them that it wasn't bad enough.

| Whom | By when | How |
| --- | --- | --- |
| The people | Three days after we noticed, even if we don't know everything yet. What we learn later goes into a second email | [An email](#what-the-email-says), and a line on Home and Today for 90 days. For whoever hasn't signed in, the line is all there is, because we have no address of theirs |
| The Privacy Commissioner of Canada | The same day as the people. What is missing [can follow](https://gazette.gc.ca/rp-pr/p2/2018/2018-04-18/html/sor-dors64-eng.html) | [The form for businesses](https://www.priv.gc.ca/en/report-a-concern/report-a-privacy-breach-at-your-organization/report-a-privacy-breach-at-your-business/) |
| The Federal Trade Commission in the United States | From 500 people on, the same day as them. Below that, within 60 days after the end of the year | [Its form](https://www.ftc.gov/business-guidance/health-breach-form) |
| The company whose server or key it was | On the first day | Its support |
| The local police | On the first day, if someone broke in | By phone |

Canada wants this as soon as feasible, and the United States [within 60 days at the very latest](https://www.ftc.gov/business-guidance/resources/complying-ftcs-health-breach-notification-rule-0). The three days are our own.

## What the email says

Both countries ask for each of these parts.

> **Subject:** Someone may have seen your diary
>
> On {day} we found out that {what happened}. It was like that from {day} to {day}. {Who saw it, or that we don’t know.}
>
> **What could be seen:** {such as what you wrote from {day} to {day}, and your email address}
>
> **What we’ve done:** {such as closed it, and signed everyone out}
>
> **What you can do:** {such as be careful with emails that know what is in your diary}
>
> I’m sorry. If you have a question, just answer this email. What we find out later will also be on https://bowlandpage.com.
>
> Zoe

It comes from privacy@bowlandpage.com, and quotes nothing they wrote.

## Afterwards

- **Find the cause,** and write a test that would have noticed it.
- **Write it into a list,** also when nobody saw anything: what happened and when, how many people, which kind of things, what we did and whom we told. Canada wants to see it [for 24 months](https://gazette.gc.ca/rp-pr/p2/2018/2018-04-18/html/sor-dors64-eng.html), and Quebec [for five years](https://www.blg.com/en/insights/2022/07/update-on-new-quebec-confidentiality-incidents-and-record-keeping-requirements), so we keep it for five. Zoe has this list, because the repo is public.
- **Change this page** where it didn't fit.

## Before the site opens

- [ ] An email to privacy@bowlandpage.com reaches Zoe.
- [ ] The agreements with DigitalOcean, Anthropic and Resend name that address for bad news.
- [ ] This email can go to everyone at once. So far, the server can only send [the one on Mondays](../product/week.md#the-email-on-mondays). Resend's free plan also stops at [100 a day](limits-and-costs.md), so with more people than that, Zoe pays for one month first.
- [ ] Zoe has gone through this page once with a made-up case.

## Questions for the lawyer

1. Does the [Health Breach Notification Rule](https://www.ftc.gov/business-guidance/resources/complying-ftcs-health-breach-notification-rule-0) of the United States hold for us? A diet app is one of its examples. But it is about records that can draw on more than one source, and here people write everything themselves, on the site or in Telegram. If it holds, it also asks for a letter instead of the email for whoever wants one, for a free phone number when we can't reach ten people or more, and that we tell DigitalOcean beforehand.
2. Alberta, Quebec and the single states have laws of their own. Whom do we tell there? We ask whether someone lives in Canada or the United States, and don't keep the answer.
3. Canada only wants to hear about a real risk of significant harm. Is it right to report every case, or is that too much?
4. Does the email say enough, and are three days soon enough?
