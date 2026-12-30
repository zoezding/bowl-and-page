# Deployment

## Without a server

Since 29 December 2026 the live site is only files: the table of food, the Food Almanac with its questions, the example week and a short privacy page. Zoe stopped working on the diary, and DigitalOcean hosts [up to three apps like this for free](https://docs.digitalocean.com/products/app-platform/details/pricing/), with 1 GB of traffic a month. The rest of this page is about the site with the diary.

- **`npm run build:book`** builds the same page with `isOnlyTheBook` set. Then `web/src/api/onlyTheBook.ts` answers in place of the server, always like for someone without an account. Nothing leads to the diary, and nothing promises that sign-ups open later.
- **`web/only-the-book.js`** writes what the server would send: the chapters, sections, answers and foods as JSON in `dist/book/`, and an HTML file for each section, with its words and its preview for chat apps.
- **The answers are in those files,** so whoever looks for them finds them. They are in this repo anyway.
- **Stickers stay in the browser.** Of the hidden badges, only the two for finished chapters are left.
- **CI builds both,** and compares every section, every answer and every ready-made page with what the server says. So a change in `content/` needs nothing else.
- **Nobody can set headers there,** so the content security policy and `noindex` are in the HTML.

### Switching to it

Once, in this order. The database goes last, because the server stops without it.

1. **Keep what matters.** In Settings on the site, "Download everything" saves your own diary. The database can't be brought back afterwards.
2. **The app.** In App Platform, open `bowl-and-page`, then Settings, then App Spec. Replace everything there with `.do/app.yaml`, and save. The keys and tokens of the server go with it. If the build fails, the site before stays online.
3. **Look at it.** https://bowlandpage.com/privacy says "a small book about food".
4. **The database.** Under Databases, open `bowl-and-page`, then Settings, then Destroy. Until then, it costs US$15.15 a month.

**To bring the diary back,** create the database as in [Putting it online](#putting-it-online), and use `.do/app-with-the-diary.yaml` there.

## Going live

- One repo holds `server/`, `web/`, `policy/`, `content/`, `openapi.yaml` and one `Dockerfile`.
- Tests run on every push. After a merge into `main`, App Platform builds the image and puts it online by itself. Its builds get [8 cores, 15 GB of memory and up to an hour](https://docs.digitalocean.com/products/app-platform/details/limits/), which is enough to compile Swift.
- **The image** is built in this order: the page, the rules, then the server. The result goes into `swift:6.4.4-slim`.
- **The time zones** are Ubuntu's, from `tzdata-icu`, and every new version of the server gets the newest ones. Swift brings its own, but they [are from 2025](https://github.com/swiftlang/swift-foundation-icu/issues/107), when Vancouver and Edmonton still changed their clocks.
- **The settings of the site** are in `.do/app-with-the-diary.yaml`: Toronto, 512 MB, one server, checked at `/health`, connected to the database. Keys are typed into App Platform and encrypted there.
- **`/health`** asks the database something and only answers `200` if it replies. Without its database, the server doesn't even start.
- **Only the app may reach the database.** That also means [a build can't](https://docs.digitalocean.com/products/app-platform/details/limits/), so [tables are changed](data.md#changing-the-tables) when the server starts.
- **Everything between the app and the database is encrypted,** and the server checks that it reached ours: DigitalOcean gives each database a certificate for that. Without the certificate, the server only takes a database on its own computer, and otherwise doesn't start.
- **The smallest database takes [22 connections](https://docs.digitalocean.com/products/databases/postgresql/details/limits/).** Each server uses at most 8, so two fit during a deploy.
- **Nothing is kept on the server's disk.** A restart empties it.
- When the server stops, it first finishes the requests it has.
- **Cloudflare only does DNS for bowlandpage.com,** without its proxy. App Platform [already sends its traffic through Cloudflare's network](https://docs.digitalocean.com/products/app-platform/details/limits/), so the privacy policy has to name Cloudflare.
- There is no separate test site in v0. We test on our own computer, with PostgreSQL in Docker.

### Putting it online

Once, in this order. Zoe does what needs her password, her card or her yes. Correct these steps where they turn out different.

1. **DigitalOcean.** Make an account and add a way to pay. The server costs [US$5 a month](https://docs.digitalocean.com/products/app-platform/details/pricing/).
2. **The app.** Create an app from the GitHub repo `zoezding/bowl-and-page`, branch `main`. Give DigitalOcean access to this one repo only.
3. **The database.** Create a PostgreSQL database in Toronto with the name `bowl-and-page`. Take version 17, because our tests use it. Take [Standard Edition](https://docs.digitalocean.com/products/databases/postgresql/how-to/create/), Basic, with 1 GB of memory, for [US$15.15 a month](limits-and-costs.md). The edition can't be changed later, and Advanced starts at US$130 a month. Turn off "Enable Storage Autoscaling", which is on at first, or the price can rise without anyone deciding it.
4. **Only the app.** In the database, under Network Access, add the app as the only trusted source. Until then, it takes connections from anywhere.
5. **The app's settings.** In the app, under Settings, App Spec, upload `.do/app-with-the-diary.yaml`. Do the same whenever that file changes, because App Platform keeps its own copy.
6. **Look at it** at the address that ends in `ondigitalocean.app`. `/health` answers `200`.
7. **The domain, at Cloudflare.** Two `CNAME` records, `@` and `www`, both to that address. Set them to "DNS only". DNSSEC has to be off, because [App Platform doesn't support it](https://docs.digitalocean.com/products/app-platform/how-to/manage-domains/). App Platform gets the certificate by itself. The server sends everyone at `www` on to the address without it, because a browser keeps their cookies apart.
8. **The key for Claude.** In the Claude Console, make a workspace for the site, set its limit to US$10 a month, and make a key in it. In App Platform, under Settings, open `site` and its Environment Variables. Add `ANTHROPIC_API_KEY`, for run time, with Encrypt. Until then, entries are saved and wait. `.do/app-with-the-diary.yaml` doesn't have the key, and DigitalOcean doesn't say whether uploading that file again keeps it. So look afterwards.
9. **Signing in.** Make a project in Google Cloud. On its [Branding page](https://console.developers.google.com/auth/branding), fill in our name and an email address. On the [Audience page](https://console.developers.google.com/auth/audience), choose External and leave it in Testing. On the [Clients page](https://console.developers.google.com/auth/clients), create a client for a web application, with two "Authorized redirect URIs": `https://bowlandpage.com/auth/google/callback` and `http://localhost:8080/auth/google/callback`. Google [shows the secret only once](https://support.google.com/cloud/answer/15549257). Put both values into your own `.env` first, as `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`, and sign in on localhost. Then add them in App Platform, like the key for Claude.
10. **The test bot.** In Telegram, write `/newbot` to @BotFather. It asks for a name, and for a username that ends in `bot`, and answers with a token. Open the new bot and press Start, because a bot can't write to anyone first. Then open `https://api.telegram.org/bot<token>/getUpdates` in the browser. The number after `"chat":{"id":` is the chat. Put both into your own `.env` first, as `TEST_BOT_TOKEN` and `TEST_BOT_CHAT`, and start the server. Then stop the database with `docker compose stop db`, and open Today twice: one message arrives, not two. After that, add both in App Platform, like the key for Claude.
11. **The outside check.** In DigitalOcean, under Uptime, press "Create Uptime Check" and enter `https://bowlandpage.com/health`. [The first one is free](https://docs.digitalocean.com/products/uptime/details/pricing/). Then open the check, press ["Create Uptime Alert"](https://docs.digitalocean.com/products/uptime/how-to/create-alerts/), and choose "Downtime" with 5 minutes. The email goes to the address of the account.
12. **The bot for friends.** Make a second bot with @BotFather, as in number 10. Friends see its name, such as “Bowl & Page”. In App Platform, add its token as `FRIENDS_BOT_TOKEN`, like the key for Claude. The server tells Telegram its address by itself, and a minute later Settings has “Connect Telegram”. This bot doesn't work on your own computer, because Telegram [only sends messages to an address with HTTPS](https://core.telegram.org/bots/api#setwebhook).
13. **The email on Mondays.** Answers to it go to privacy@bowlandpage.com, so that address has to reach you first. Make an account at [Resend](https://resend.com), and add the domain `bowlandpage.com`. It names three records, and ["Sign in to Cloudflare"](https://resend.com/docs/dashboard/domains/cloudflare) adds them by itself. They are for `send` and `resend._domainkey`, so they change nothing about the site or about email to us. Then make an API key with "Sending access" for this one domain. In App Platform, add it as `RESEND_API_KEY`, like the key for Claude. After that, Settings has “Email on Mondays”. Turn it on during a Monday, and the email about last week comes within ten minutes, if that week has a summary.

- **When a build fails,** the version before stays online, and Zoe gets an email.
- **To go back,** choose an earlier version under Activity in App Platform, or revert the pull request. App Platform doesn't offer versions with other database settings, so none from before the database.
- **If building Swift takes App Platform too long or too much memory,** build the image on GitHub, which already does so for every pull request, and let App Platform fetch it.

## Settings and keys

The server reads them from environment variables only. `.env.example` lists them, and no key is ever in the repo. The image already knows its own port, and that links of invites start with https://bowlandpage.com. [Why not from the command line](versions.md#held-back-on-purpose).

## What the browser may do

The server sends these with every page:

- A content security policy that only lets the page load things from our own address.
- `Referrer-Policy: same-origin`, so an invite link never reaches another site.

**A visitor's IP address** comes in the header `do-connecting-ip`, which [App Platform adds](https://docs.digitalocean.com/support/where-can-i-find-the-client-ip-address-of-a-request-connecting-to-my-app/). The usual `x-forwarded-for` has the address of one of their own servers. We only need it for [one limit](limits-and-costs.md#limits). Their page doesn't say whether a visitor can send that header too. If so, the limit doesn't stop them, and what they make is still deleted after seven days.

## Accounts Zoe has to open

| Account | For |
| --- | --- |
| GitHub | The repo. It's there, and public |
| DigitalOcean | The server, and the smallest managed PostgreSQL in Toronto |
| Cloudflare | bowlandpage.com, and mail to privacy@bowlandpage.com |
| Google Cloud | One project for signing in, with two return addresses: one on bowlandpage.com and one on localhost |
| Claude API | Start with the smallest amount, and set the cap of US$10 a month |
| Telegram | Two bots from @BotFather: one for messages about errors, and one for friends |

## Backups and deleting

- The database can [go back to any moment in the last 7 days](https://docs.digitalocean.com/products/databases/postgresql/details/limits/). That makes a new database next to the old one.
- **Practise it once before the first invite.** Write an entry, note the time, delete it, and restore to just before. Let your own IP address in for a moment to look. Write down the steps and how long they took, never the address of the database. Then delete the extra database, because it costs money.
- **What the privacy policy promises:** after someone deletes their account, it's gone from the site at once. Backups hold it for up to 7 more days, and the AI provider usually deletes it within 30 days. We can't remove single records from either of those two.
- **Going back brings back what people deleted since.** Before the site uses the new database, delete there every account and entry that the old one no longer has. Practise this too.

## Hearing about errors

- **The log** has a request number, the method, the shape of the address such as `/invite/{code}`, the status and how long it took. Never what someone wrote. It is our own, because Hummingbird's writes the whole address, with invite codes and Google's one-time codes in it. The price is that it can't tell one page from another: they are all `/**`, and an address that is missing is too.
- **When an entry can't be sorted,** the log says why, such as `Claude answered 401`. That is a wrong key. 400 or 429 can mean that the limit at Anthropic is reached, and 529 that Claude has too much to do.
- **“Claude's money for this month is used up”** means that [our own limit](limits-and-costs.md#limits) is reached. Nothing is broken. To let Claude go on before the next month, set `CLAUDE_DOLLARS_PER_MONTH` higher in App Platform, and keep it below the limit in the Claude Console.
- **The test bot tells Zoe** when something fails, when the AI suddenly costs a lot more, and when an entry couldn't be sorted for 24 hours. A message has the kind of error, the address it happened at and the request number, and nothing anyone wrote. The same error is sent at most once an hour.
- **These messages are what our own code writes into the log as an error.** What a library writes there stays in the log, because it can quote a row of the database. An entry that can't be sorted is only an error from the third try on, after more than a minute, or at once when only we can fix it, such as a wrong key.
- **When Telegram is out of reach,** a message is lost, and everything else goes on.
- **A free outside service** opens `/health` again and again, and emails her when the site is down. It also counts as down when the database is.
