# Home and signing in

Before signing in you can write three entries, find badges, read 35 sections with examples and answer their questions. After signing in, the other 12 sections are cut open, your entries and badges are kept for good, and the lessons change to your own meals.

Everyone opens the same address. Signed out, you see the home page. Signed in, you go straight to Today.

| Page | Signed out | Signed in |
| --- | --- | --- |
| Home | A table of food, with the title and the box to write in, in the bowl. After the first entry it turns to the diary page, where the three entries and their badges stay | Not shown. You go straight to Today |
| Today | None | The box, today's entries, the badge you just found and its question. Without Telegram connected, one line suggests it |
| Food Almanac | 35 sections can be read with examples, put back and answered. A right answer puts the badge on the cover for seven days. The other 12 sections are uncut, and show only their one-line summary and first sentence | The cover holds your own badges, the examples become your meals, and you can put foods back, fill in blanks and write in the margins |
| Chapter challenge | None | Yes |
| Week | A summary that says it is an example | Your own |
| Settings | None | Yes, with the small page for connecting Telegram |

The example lessons and the example summary are written beforehand and need no AI, so everything but the 12 uncut sections is open to anyone.

## How friends get in: Zoe saved them a seat

The pictures are in [`design/screens/`](../design/screens/README.md), under `invite/`.

1. **Send a link.** Zoe runs a command with the friend's name, one line for them, and up to four foods they like. It gives her a link, and she sends it in a chat herself. The chat shows a preview titled “Ming, Zoe saved you a seat”, with a picture that is the same for every friend.
2. **Open it.** It is the same table as the home page, with a name tag on the bowl and Zoe's line to them. The four foods they like are closest to the bowl.
3. **Sit down.** They tap “Sit down”. The table lies flat, the foods stand up one after another, the name tag moves behind the bowl, and the bowl asks “What did you eat last?” From there it goes on as in [From trial to sign-in](#from-trial-to-sign-in).
4. **After signing in.** The name tag is taped beside the date on the first page of the diary. Tapping it shows the line again.
5. **Zoe hears about it.** When the friend writes their first entry, Zoe gets “Ming sat down.” in Telegram. It doesn't say what they wrote.

Anyone who has the link can see the name and the line, so nothing private goes in it. In v0, friends can't invite others.

## From trial to sign-in

1. **Before the first entry.** Pressing Write it down on the home page brings up a small slip of paper. Nothing is sent until both boxes are ticked. In an emergency it doesn't wait for the ticks: the browser recognises it and tells them right away to call for help. The slip says three things: what they write goes to an AI provider, it's kept for seven days without an account, and it can't be found from another browser. The seven days count from the two ticks, and the page gives the date. After that, an invite link works again from the start. From the first entry on, that browser opens the diary page in place of the table. The two ticks are “I’m 18 or older” and “Send what I write to your AI provider, which sorts it into foods and feelings”. They are asked once. Someone who signs in without a trial ticks them before their first entry in Today. If they connect Telegram first, they tick them on that small page in Settings. v1 also asks for a country: outside Canada and the United States it explains that the site isn't open there yet, and the example lessons can still be read.
2. **Three trial entries.** Each one finds a badge and can be answered, and the limit of two a day doesn't apply. Which badge it finds follows the [trial list](badge-rules.md#what-the-three-trial-entries-find). After the first entry, say how much more this dish has to teach, such as “20 more to learn from this bowl”. Say only how many, not which, to keep the surprise. The small fact about a new food comes below, and it answers the question on the card from the home page. A small line next to it says how many entries are left.
3. **Ask them to sign in.** After three entries, or when they tap an uncut section. After a sticker in the Food Almanac, one line in the margin mentions it too. No pop-ups, and no hurry in the middle of a question.
4. **The sign-in page.** One line, “Keep your 3 entries and 2 badges”, or “Cut open ‘Kinds of fat’” for someone coming from an uncut section. One button, “Continue with Google”, with a note below about who can see what they write. Ask Google only for the email address and account ID, and no other permission.
5. **Back on the site.** Straight to Today, with the three trial entries and their badges, and a line that says “Your 3 entries are here”. Someone who came from the Food Almanac returns to the page they were on. There is no form to fill in. The time zone is set from the browser, and Settings can change it.
6. **Coming back later.** You stay signed in for 30 days, counted again each time you visit. Signing out is in Settings, and leads to the Sign in page that says “Open your diary”.

**Suggesting Telegram**

- Someone who is signed in but hasn't connected it sees one line under the box in Today, such as “You can also log by texting our Telegram bot. Set it up”. It leads to the small page in Settings.
- “Not now” puts it away, and from then on it is only in Settings. It also goes away once Telegram is connected.

### When something goes wrong

| Case | What happens |
| --- | --- |
| They cancel at Google | Back to the page they were on: “You’re not signed in yet. Everything you wrote is still here.” |
| Google doesn't answer | “Google isn’t answering, so you can’t sign in right now.” It gives the date their entries are kept until, and a button to try again |
| There is no connection when they write | “Not saved. Check your connection and try again.” The words stay in the box |
| They open the link inside a chat app, where Google doesn't allow signing in | Before the first entry: “Open this in Safari or Chrome”, with a button that copies the link |
| They sign in halfway through typing | The words are still in the box when they come back |
| This Google account has signed in before | The three trial entries join the existing diary, each one once, and badges keep the progress they had |
| They write about barely eating or making themselves vomit during the trial | Don't ask them to sign in. Show only where to get help |
| They lose their Google account | We can't recognise them, and the diary can't be recovered. Settings reminds people that they can export it from time to time |
<<<<<<< HEAD
| In v0, someone without an invite opens the site or taps Sign in | They can see the home page and the example lessons. The 12 uncut sections say “Sign-ups open later.”, and where the box would be it says “We’re testing with a few friends right now. Pick anything on the table.” They can't sign in. Every food on the table can be tapped, and the plate then tells one small fact about it |
=======
| In v0, someone without an invite opens the site or taps Sign in | They can see the home page and the example lessons. The 12 uncut sections say “Sign-ups open later.”, and where the box would be it says “We’re testing with a few friends right now.” They can't sign in. Every food on the table can be tapped, and the bowl then tells one small fact about it |
>>>>>>> 7e4fb60 (Put a bowl on the table in place of the plate)
| An invite link is already connected to a Google account, and someone opens it again | It says “This seat is taken. Ask Zoe for one of your own.” Below is “Is it yours? Sign in”, for the same person on another phone or browser. The name doesn't show |
| A second Google account tries to use a connected invite | “This seat is taken.” The entries of that browser's trial stay until their date |
| The link is wrong, or its account was deleted | The page for people without an invite |
| A new Google account signs in without an invite | The page for people without an invite. We keep nothing about that account |

## Accounts

- v0 is only for friends with an invite. One invite link connects to one Google account. Without an invite nobody can write or make an account. Someone who has an account can sign in from any browser.
- A trial of three entries comes before signing in. See [From trial to sign-in](#from-trial-to-sign-in).
- Signing in only works with Google (OAuth). There are no passwords and no email sign-up. Apple joins when there is an iPhone app.
- What someone wrote without an account is kept for seven days and then deleted.
- **Deleting an account.** The page first asks “Delete your diary and all 12 entries? This can’t be undone.”, with “Delete everything” and “Keep my diary”. The account, its entries and its invite leave the site at once, and the backups within seven days.
- You must be 18 or older, and confirm it before the first entry. v1 is open only to Canada and the United States.

## Home: a table of food

It uses the coloured version. The pictures are in [`design/screens/`](../design/screens/README.md), under `home/` and `invite/`.

- **Writing a meal:** type in the bowl, or put a food in it and the sentence writes itself. Take the food off again and the word goes. A food you type jumps into the bowl by itself.
- **Foods:** they are the drawings of the food badges, as paper cut-outs. A short word list in the page recognises which food you wrote, without AI. Nothing is sent or saved before you press Write it down.
- **Light:** the same as the light on the paper, using the visitor's local time. By day it's the shadow of a window and leaves, at night a lamp that follows the pointer on a computer. On a phone the light moves to the present time and stops, and doesn't follow a finger.
- **After you write:** it turns to the diary page and carries on with the moment described above. The outline flies out of the sentence, and then comes the question.

Home has four movements of its own, also chosen by Zoe.

| Movement | On a phone and a computer | Only on a computer |
| --- | --- | --- |
| Sitting down | At first you look down on a table of food. When you sit, the table lies flat and the foods stand up one after another like cardboard, with shadows on the table | Moving the pointer left and right shifts the foods in front against those behind |
| A question under a food | Pick up a food, and a small card shows where it was. Under the noodles it says “How old can a bowl of noodles be?” After you write the entry, the New food line in Today is the answer. Only one card shows at a time | Nothing extra |
| Everything wobbles | Put a food down, and the ones next to it wobble | Moving the pointer past quickly makes foods wobble too |
| Daybreak when you open it | The light moves from early morning to the visitor's present time and the foods land on the table, in about two and a half seconds. At night, it gets dark and the lamp comes on | Nothing extra |

- **When it sits down:** with a name tag, tap “Sit down” or any food. Without a name tag, or without an invite, it sits down by itself after about two seconds, and you can already type. If the seat is taken, or the page is open inside a chat app, it doesn't sit down.
- **Only show the card that Today will answer:** go by the first food in the sentence. A dish such as beef noodle soup counts as noodles. If the first food isn't on the table, such as tofu, no card shows. While the bowl is still empty, picking up a food gives a glimpse of its question.
- **A card never covers words:** not the title, the box, the buttons, the name tag or the header. If there is no free space, it waits.
- **The questions are written beforehand.** There are 16, with the food facts under `content/`, and AI writes none of them. Without an invite, tapping a food shows the answer in the bowl, with no card.
- **The moment from writing a meal to its question doesn't change.**
- If someone turned motion off in their system, the page starts already seated, and the light stays at the present time.
- **It fits in the window, so nobody has to scroll.** In a low window everything gets smaller together, down to three quarters. Only below that, such as on a phone held sideways, does it scroll.
