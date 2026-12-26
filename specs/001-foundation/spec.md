# 001 Foundation

Status: in review, together with its [plan](plan.md) and [tasks](tasks.md)

## Why

Friends should be able to try the diary before they make an account, and trust that what they write is kept and stays theirs. Everything else we plan stands on this.

When it is done, the site is live and saves entries as plain words. It doesn't find foods or badges yet. Only Zoe uses it, because no friend gets an invite before `002-log-a-meal` can answer worrying entries.

## What people can do

### A friend with an invite

1. **Gets a link.** Zoe makes one with their name, a line from her and up to four foods they like, and sends it in a chat. The chat shows a preview: "Ming, Zoe saved you a seat".
2. **Opens it.** They see a table of food, with a name tag on the plate. It holds their name and Zoe's line. The foods they like lie closest to the plate.
3. **Sits down.** "Sit down" moves the tag to the edge of the plate, which now asks "What did you eat last?"
4. **Writes.** Before the first entry, a slip asks them to tick two boxes. Then the entry appears on the first page of their diary, with the time and how many entries are left to try.
5. **Signs in.** After the third entry, or sooner if they like. There is one button, "Continue with Google". The page says who can see what they write, and what we ask Google for.
6. **Lands on Today.** It says "Your 3 entries are here." The name tag is taped to page one, and tapping it shows Zoe's line again. They can keep writing.
7. **Looks after the diary.** In Settings they can change the time zone, download everything, sign out, or delete the account.

They can also sign in without trying first. Today then asks for the two ticks.

### Someone without an invite

8. **Looks around.** They see the same table, with no box to write in: "We're testing with a few friends right now. Pick anything on the table." Tapping a food puts it on the plate with one small fact about it.

### Zoe

9. **Hears who came.** When a friend writes their first entry, Telegram tells her "Ming sat down." It never says what they wrote.
10. **Hears when something breaks.** An error on the server sends her a Telegram message. If the whole site is down, a separate service tells her.

## How it looks

| State | Picture |
| --- | --- |
| Home | [web](../../design/screens/home/day-web.webp), [phone](../../design/screens/home/day-phone.webp) |
| Home, the two ticks | [web](../../design/screens/home/ticks-web.webp), [phone](../../design/screens/home/ticks-phone.webp) |
| Home, an emergency | [web](../../design/screens/home/emergency-web.webp), [phone](../../design/screens/home/emergency-phone.webp) |
| Home, no invite | [web](../../design/screens/home/no-invite-web.webp), [phone](../../design/screens/home/no-invite-phone.webp) |
| Home, no invite, a food picked | [web](../../design/screens/home/no-invite-food-web.webp), [phone](../../design/screens/home/no-invite-food-phone.webp) |
| Invite, the preview in a chat | [picture](../../design/screens/invite/link-preview.webp) |
| Invite, opened | [web](../../design/screens/invite/name-tag-web.webp), [phone](../../design/screens/invite/name-tag-phone.webp) |
| Invite, seated | [web](../../design/screens/invite/seated-web.webp), [phone](../../design/screens/invite/seated-phone.webp) |
| Invite, seat taken | [web](../../design/screens/invite/taken-web.webp), [phone](../../design/screens/invite/taken-phone.webp) |
| Invite, opened inside a chat app | [phone](../../design/screens/invite/in-chat-app-phone.webp) |
| Trial, first entry | [web](../../design/screens/today/trial-first-web.webp), [phone](../../design/screens/today/trial-first-phone.webp) |
| Trial, three entries | [web](../../design/screens/today/trial-full-web.webp), [phone](../../design/screens/today/trial-full-phone.webp) |
| Sign in, after a trial | [web](../../design/screens/sign-in/after-trial-web.webp), [phone](../../design/screens/sign-in/after-trial-phone.webp) |
| Sign in, without a trial | [web](../../design/screens/sign-in/no-trial-web.webp), [phone](../../design/screens/sign-in/no-trial-phone.webp) |
| Sign in, cancelled at Google | [web](../../design/screens/sign-in/cancelled-web.webp), [phone](../../design/screens/sign-in/cancelled-phone.webp) |
| Sign in, Google is down | [web](../../design/screens/sign-in/google-down-web.webp), [phone](../../design/screens/sign-in/google-down-phone.webp) |
| Today, just signed in after a trial | [web](../../design/screens/today/first-sign-in-web.webp), [phone](../../design/screens/today/first-sign-in-phone.webp) |
| Today, just signed in without a trial | [web](../../design/screens/today/no-trial-web.webp), [phone](../../design/screens/today/no-trial-phone.webp) |
| Today, nothing written yet | [web](../../design/screens/today/empty-web.webp), [phone](../../design/screens/today/empty-phone.webp) |
| Today, an emergency | [web](../../design/screens/today/emergency-web.webp), [phone](../../design/screens/today/emergency-phone.webp) |
| Settings | [web](../../design/screens/settings/settings-web.webp), [phone](../../design/screens/settings/settings-phone.webp) |

The pictures show the finished site, so many hold things from later features. See R28.

## Rules

### Invites

- **R1.** An invite connects to one Google account. Opening the link doesn't use it up, because chat apps open it too, to make the preview.
- **R2.** Anyone who has the link can see the name and Zoe's line, so nothing private goes in the line. Once the invite is connected, only that account sees them.
- **R3.** Without an invite, nobody can write or make an account. Someone who already has an account can sign in from any browser.
- **R4.** Friends can't invite others in v0.
- **R5.** Search engines are asked not to list invite links.

### The trial

- **R6.** The two ticks are "I'm 18 or older" and "Send what I write to your AI provider, which sorts it into foods and feelings". Nothing leaves the browser until both are ticked. We ask once.
- **R7.** This feature sends nothing to an AI provider yet. We ask now so that `002-log-a-meal` doesn't have to.
- **R8.** An invite gives three trial entries. They are kept for seven days from the ticks and then deleted. The page gives the date. After that, the link works again from the start.
- **R9.** From the first entry on, that browser opens the diary page in place of the table.
- **R10.** We suggest signing in only after the third entry, on the page itself. There is no pop-up and no countdown.

### Entries

- **R11.** An entry is saved exactly as written, with the moment it was sent. Working out times such as "at 8" comes with `002-log-a-meal`.
- **R12.** People type what they ate. Tapping or dragging foods into the plate comes with `003-badges`, and so do foods that hop onto it while someone types. Until then, the box says "What did you eat?" instead of "Type it, or drag it here".
- **R13.** An entry holds up to 500 characters. Close to that, the page says how many are left. Past it, the entry can't be sent, the words stay in the box, and the page says "That's 12 characters over. Try one meal at a time."
- **R14.** Pressing twice, or sending again after a bad connection, saves one entry.
- **R15.** Words that aren't saved yet stay in the box, also after going to Google and back.
- **R16.** The time zone comes from the browser and can be changed in Settings. A new day starts at midnight in that time zone. Changing it leaves earlier entries on the day they were written.
- **R17.** The three latest earlier days with entries sit closed below the open one, as folds. A tap opens a day. Just after signing in, the day of the newest entry is open.

### Safety

- **R18.** The first check on any entry, even before the ticks, is for an emergency. It runs in the browser, against one English word list that the server uses too. If it matches, the page shows only "Call 911 or your local emergency number now." and a way back to the words.
- **R19.** Once the ticks are done, an emergency entry is saved like any other. The message never waits for that. Before the ticks, the words stay in the box.

### Signing in

- **R20.** Google is the only way in. We ask it for an email address and an account ID, and nothing else.
- **R21.** The first time, the trial becomes the account. If that Google account has a diary already, the trial's entries join it, each one once.
- **R22.** People stay signed in until 30 days pass without a visit. Signing out leads to the Sign in page that says "Open your diary".

### People's data

- **R23.** Nobody can see, change or delete anything that belongs to someone else.
- **R24.** The download holds everything we keep about that person, in one file.
- **R25.** Before deleting an account, the page asks "Delete your diary and all 12 entries? This can't be undone.", with "Delete everything" and "Keep my diary". Deleting removes the account, its entries and its invite from the site at once, and from backups within seven days.
- **R26.** What people write never appears in a log or an alert. Neither does an invite code.
- **R27.** Home and Sign in link to two pages, Privacy policy and Your health data. They describe what the site does today, not what we plan. Home and Today also say "General knowledge, not medical advice. A dietitian hasn't reviewed it yet."

### Reading the pictures

- **R28.** Leave out what belongs to a later feature, and put nothing in its place: badges, questions, highlighted words, "Undo" and "Edit", anything about Telegram, and links to the Food Almanac, Week and example pages. "Keep your 3 entries and 5 badges" becomes "Keep your 3 entries". Movement and light wait for `003-badges`.

## When things go wrong

| What happens | What they see |
| --- | --- |
| The link opens inside a chat app, where Google sign-in doesn't work | Before they write: "Open this in Safari or Chrome", with a button that copies the link |
| Someone else opens a link that is already connected | "This seat is taken. Ask Zoe for one of your own." and "Is it yours? Sign in" |
| The link is wrong, or its account was deleted | The page for people without an invite |
| A new Google account signs in without an invite | The page for people without an invite. We keep nothing about that account |
| A second Google account tries to use a connected invite | "This seat is taken." Entries from that browser's trial stay until their date |
| They cancel at Google | The page they came from: "You're not signed in yet. Everything you wrote is still here." |
| Google doesn't answer | "Google isn't answering, so you can't sign in right now." It gives the date the entries are kept until, and a button to try again |
| There is no connection | "Not saved. Check your connection and try again." The words stay in the box |
| They lose their Google account | We can't find the diary for them. Settings says so, and suggests saving a copy now and then |

## Not included

- Finding foods, feelings and times, undo and edit, the reply to words that have nothing to do with food, and every help message except the emergency one: `002-log-a-meal`.
- Badges, questions, movement, light that follows the hour, and reaching days older than the three below today: `003-badges`.
- The Food Almanac, Telegram logging and Week: `004`, `006` and `007`.
- Asking which country someone is in, sign-ups without an invite, email, and trial limits for each network address or day: `008-open-to-everyone`. In v0 each invite already stops at three entries.

## Done when

- [ ] On a phone, an invite link sent in a chat leads to three entries, then Google, then Today with all three there. The same works on a computer.
- [ ] Without an invite there is no box to write in, and a new Google account can't get in.
- [ ] One invite can't be used by two Google accounts.
- [ ] With two accounts, neither can read, change or delete anything of the other's. A test tries every address the site has.
- [ ] Every row of "When things go wrong" has been tried on a phone and on a computer.
- [ ] "Ate peanuts, can't breathe", written before the ticks, shows the emergency line and sends nothing.
- [ ] The download holds every entry. After deleting the account, the database holds nothing about that person.
- [ ] A trial that is past its date is gone within a day.
- [ ] A made-up error reaches Zoe's phone without a word of any entry in it. Stopping the server reaches her too.
- [ ] A deleted entry has been brought back from a backup once, and the README says how.

## Open questions

None. The seven we had were settled on 25 December 2026 and are now R8, R12, R15, R17, R19, R22 and R25, and the last line of "Not included".
