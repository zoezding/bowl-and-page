# Invites, trial and signing in

How someone gets from a link in a chat to a diary of their own. What they see is in [Home and signing in](../product/home-and-sign-in.md). It is built in [step 0](build-order.md#step-0-the-foundation).

## Invites

- **One command makes a link:** `invite "Ming" --line "…" --foods noodles,eggs,coffee,greens`. Without a line, the name tag only has the name and Zoe's. Without foods, the table is laid as usual. A food has to be one of the 16 in `content/table.json`. The name tag has room for 24 characters in the name and 120 in the line.
- **It runs where the database is.** Only the app may reach the database, so on the live site the command runs in the App Platform console, as `./App invite "Ming"`. It shows the link once. The database only has a hash of the code, so nobody can look a link up again.
- **The code has 16 characters,** without the ones that look alike, so nobody finds one by trying.
- **Opening a link** makes the server remember that this browser has an invite, and only then is there a box to write in. The name, the line and the four foods come with [`GET /api/session`](api.md#who-is-this).
- **A wrong link** shows the page as everyone sees it, and doesn't take away an invite this browser already has.
- **Once an invite is connected to an account,** a browser that isn't signed in only sees that the seat is taken, with a link to sign in, and no name. Only the account it connected to still sees the name and the line.
- **The server writes the preview.** Chat apps don't run the code of a page, so the HTML of `GET /invite/{code}` already holds the Open Graph title and picture. They stand between two comments in `web/index.html`. The picture is always the same, 1200 × 630. The address has `noindex`, so search engines leave it out.
- **Opening a link doesn't use it up, and doesn't tell Zoe.** Chat apps open it first, to make the preview.
- **"Ming sat down." goes out once their first entry is saved,** or when they tick the two boxes to connect Telegram before that. It is one `sendMessage` to Telegram, only to Zoe. It only sends, so it doesn't have to wait for the bot in step 4. If it fails, their entry is still saved.

## The trial

- **The two ticks make a `User`** without a Google account, who expires after seven days. They travel with the first entry.
- **If our answer to the first entry gets lost,** the browser has no key to the diary yet. It sends the same entry again, and the server recognises its `id`, its words and the invite, and hands out another key. The `id` alone isn't enough, because someone else can have the same link.
- **Someone who only reads the book** gets one with their first right answer, with or without an invite. It has no invite and no ticks, and expires seven days later. Wrong answers leave nothing. For Home and Today they are still someone new, so `GET /api/session` says `stranger` or `guest`.
- **Their first entry** makes a `User` as it does for everyone, and the badges move over to it. So the seven days of a trial always count from the two ticks.

## Once the site is open to everyone

`OPEN_TO_EVERYONE` changes this, and [task 7.8](build-order.md#what-we-build) turns it on. Until then, everything above holds.

- **Nobody needs an invite.** Whoever is new is a `guest`, with a box to write in, and any Google account can have a diary.
- **An invite only brings its name tag.** Once it belongs to an account, its link shows the same table as everyone's, without the name.
- **The three entries belong to the browser,** so two of them have three each, also with the same link.
- **If our answer to the first entry gets lost,** its `id` and its words are enough for another key. The browser made up the `id`, so nobody else knows it.
- **Two at the same moment** can't wait for each other at an invite any more. For the first entry they wait by its `id`, and for signing in by the Google account.
- **Zoe only hears about friends.** For someone without an invite there is no name to send.

## Signing in with Google

- **It is closed until the server has both values from Google,** `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`. Until then, the site says "Sign-ups open later."
- "Continue with Google" is standard OpenID Connect, with `state`, `nonce` and PKCE. We only ask for `openid` and `email`.
- When they come back, the server checks the signature with jwt-kit and Google's public keys, that the answer is meant for us, and that it hasn't run out. Then it checks that no other account used the invite.
- **The three secrets of one sign-in** sit in a cookie for ten minutes, and work once. The page to come back to is chosen from a fixed list, never taken from the address. Someone who came from the book goes on from Today to the page they were on. Only their browser knows it, in `sessionStorage`.
- **How it ended** stands behind that page's address as one word, such as `/today?google=cancelled`. When entries of the trial came along, their number is there too. The page says it once, and takes it out of the address.
- **Google may take ten seconds.** After that we show the page that says it isn't answering.
- **The first time:** the Google account goes into the `User` they already have, also when they only read the book, and the date to expire goes away. Without one, the invite is enough for a new `User`. The two ticks and the time zone come with their first entry.
- **They have been here before:** the trial's entries join their old `User`. A badge that is coloured in on either side stays coloured in, with the earlier date. If badges were stopped on either side, they stay stopped, and every `HealthNote` stays. The two ticks of the trial count for someone who signed in before writing anything. Then the trial's `User` is deleted. All of it is one transaction. If Claude is reading one of the entries at that moment, it reads that one again, for the diary it is in now.
- **Every sign-in gives the browser a new key,** and the one from before opens nothing any more.
- **Signing out** deletes the key of this one browser. Someone on trial can't sign out, because the key is the only way to what they wrote.
- **We throw Google's tokens away** after use, and never read anything else of theirs.

Google needs a project in Google Cloud for this button and nothing else. [It gives us the client ID and secret](https://developers.google.com/identity/openid-connect/openid-connect). The site itself doesn't run there.

## Staying signed in

- The cookie holds 32 random bytes that code in the page can't read: `HttpOnly`, `Secure`, `SameSite=Lax`. The database only has its hash. The cookie that remembers an invite holds the code of the link, and is just as closed to code in the page. Both run out after 30 days without a visit.
- **Another site can't act for them.** The cookie is `SameSite=Lax`, and a request that changes something also has to come from bowlandpage.com.
- **No codes in the log.** An invite address and the address Google sends people back to both hold a secret. The log only writes the [shape of an address](deployment.md#hearing-about-errors), such as `/invite/{code}`.

## Browsers inside chat apps

Google [doesn't allow signing in from an embedded browser](https://developers.googleblog.com/2021/06/upcoming-security-changes-to-googles-oauth-2.0-authorization-endpoint.html), and a friend who opens the link in a chat may be in one. We notice that before the first entry and ask for Safari or Chrome. Later is too late: the trial's entries stay behind in the first browser.

Before sending invites, open a link once in every chat app the friends use.

## What Google wants from us

- **In v0, we stay in Testing.** When an app only asks for basic information, [people who aren't on the list can sign in too](https://developers.google.com/identity/protocols/oauth2/production-readiness/overview?hl=en). They see a note that the app is still being tested, so tell friends beforehand. That list doesn't keep strangers out. Our own check of the invite does.
- **Before v1, the brand is reviewed.** It usually takes [2 to 3 business days](https://developers.google.com/identity/verification/authentication-verification?authuser=7). Google looks at the home page and the privacy policy.
