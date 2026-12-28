# Home and signing in

Before signing in you can write three entries, and read the whole Food Almanac and answer its questions. Signing in is for keeping: your entries and badges stay for good, and you can write as much as you like.

Everyone opens the same address. Signed out, you see the home page. Signed in, you go straight to Today.

| Page | Signed out | Signed in |
| --- | --- | --- |
| Home | A table of food, with the title and the box to write in on the plate. After the first entry it turns to the diary page, where the three entries and their badges stay | Not shown. You go straight to Today |
| Today | None | The box, today's entries, the badge it brought and its question. Without Telegram connected, one line suggests it |
| Food Almanac | All 47 sections can be read, put back and answered. A right answer puts the badge on the cover for seven days | The same book. The badges stay, the margins show when you last had something the page is about, and you can write there |
| Chapter challenge | None | Yes |
| Week | A summary that says it is an example | Your own |
| Settings | None | Yes, with the small page for connecting Telegram |

The lessons and the example summary are written beforehand and need no AI, so they are open to anyone.

## How friends get in: Zoe saved them a seat

The pictures are in [`design/screens/`](../design/screens/README.md), under `invite/`.

1. **Send a link.** Zoe runs a command with the friend's name, one line for them, and up to four foods they like. The line and the foods can be left out, the name can't. It gives her a link, and she sends it in a chat herself. The chat shows a preview titled “Ming, Zoe saved you a seat”, with “Every bowl has a page” under it and a picture that is the same for every friend.
2. **Open it.** It is the same table as the home page, with a name tag on the plate and Zoe's line to them. The four foods they like are closest to the plate.
3. **Sit down.** They tap “Sit down”. The table lies flat, the foods stand up one after another, the name tag moves behind the plate, and the plate asks “What did you eat last?” From there it goes on as in [From trial to sign-in](#from-trial-to-sign-in).
4. **After signing in.** The name tag is taped beside the date on the first page of the diary. Tapping it shows the line again.
5. **Zoe hears about it.** When the friend writes their first entry, Zoe gets “Ming sat down.” in Telegram. It doesn't say what they wrote. If they connect Telegram before that, it comes once they have ticked the two boxes.

Anyone who has the link can see the name and the line, so nothing private goes in it. In v0, friends can't invite others.

## From trial to sign-in

1. **Before the first entry.** Pressing Write it down on the home page brings up a small slip of paper. Nothing is sent until both boxes are ticked. In an emergency it doesn't wait for the ticks: the browser recognises it and tells them right away to call for help. The same goes for someone who writes that they [don't want to live](safety-messages.md#not-wanting-to-live). The slip says three things: what they write goes to an AI provider, it's kept for seven days without an account, and it can't be found from another browser. The seven days count from the two ticks, and the page gives the date. After that, an invite link works again from the start. From the first entry on, that browser opens the diary page in place of the table. The two ticks are “I’m 18 or older” and “Send what I write to your AI provider, which sorts it into foods and feelings, and sums up my week”. They are asked once. Someone who signs in without a trial ticks them before their first entry in Today. If they connect Telegram first, they tick them on that small page in Settings. In v1, the slip first asks “I live in”: Canada, the United States, or somewhere else. For somewhere else it says “Not open where you live yet”, with a link to the Food Almanac, and nothing can be sent. We don't keep anyone's answer, and whoever has ticked before isn't asked again.
2. **Three trial entries.** Each one brings a badge and can be answered. Which badge it brings follows [the same list](badge-rules.md#one-list-from-top-to-bottom) as after signing in. After the first entry, say how much more this dish has to teach, such as “20 more to learn from this bowl”. Say only how many, not which, to keep the surprise. The small fact about a new food comes below, and it answers the question on the card from the home page. A small line next to it says how many entries are left.
3. **Ask them to sign in.** After three entries. Until signing in works, it says “Sign-ups open later.” there, and until which day the entries are kept. In the Food Almanac, one line mentions it after a sticker, and one under the cover. No pop-ups, and no hurry in the middle of a question.
4. **The sign-in page.** One line, “Keep your 3 entries and 2 badges”, or “Keep your 4 stickers” for someone who only read the book. One button, “Continue with Google”, with a note below about who can see what they write. Ask Google only for the email address and account ID, and no other permission.
5. **Back on the site.** Straight to Today, with the three trial entries and their badges, and a line that says “Your 3 entries are here”. Someone who came from the Food Almanac returns to the page they were on. There is no form to fill in. The time zone is set from the browser, and Settings can change it.
6. **Coming back later.** You stay signed in for 30 days, counted again each time you visit. Signing out is in Settings, and leads to the Sign in page that says “Open your diary”.

**Suggesting Telegram**

- Someone who is signed in but hasn't connected it sees one line under the box in Today, such as “You can also log by texting our Telegram bot. Set it up”. It leads to the small page in Settings.
- “Not now” puts it away, and from then on it is only in Settings. It also goes away once Telegram is connected, and doesn't come back when they disconnect it.
- It isn't there while badges are stopped, on a day with something serious, or while Today keeps a question from Week.

### When something goes wrong

| Case | What happens |
| --- | --- |
| They cancel at Google | Back to the page they were on: “You’re not signed in yet. Everything you wrote is still here.” |
| Google doesn't answer | “Google isn’t answering, so you can’t sign in right now.” It gives the date their entries are kept until, and a button to try again |
| There is no connection when they write | “Not saved. Check your connection and try again.” The words stay in the box |
| Their browser has no JavaScript | The home page says that the diary needs it, and leads to all 47 sections of the Food Almanac, which can be read without it |
| They open the link inside a chat app, where Google doesn't allow signing in | Before the first entry: “Open this in Safari or Chrome”, with a button that copies the link |
| They sign in halfway through typing | The words are still in the box when they come back |
| This Google account has signed in before | The three trial entries join the existing diary, each one once, and a badge that is coloured in on either side stays coloured in |
| They write about barely eating or making themselves vomit during the trial | Don't ask them to sign in. Show only where to get help |
| They lose their Google account | We can't recognise them, and the diary can't be recovered. Settings reminds people that they can export it from time to time |
| In v0, someone without an invite opens the site or taps Sign in | They can see the home page, read the whole Food Almanac and answer its questions. Where the box would be, it says “Pick anything on the table.”, and the small line at the bottom starts with “We’re testing with a few friends right now.” They can only sign in to a diary they already have, and where the book would mention signing in it says “Sign-ups open later.” Every food on the table can be tapped, and the plate then tells one small fact about it |
| They open the same link on a second phone before signing in | Both share the three entries, and each only shows its own. Once all three are written, the second one only says “Sign-ups open later.” |
| An invite link is already connected to a Google account, and someone opens it again | It says “This seat is taken. Ask Zoe for one of your own.” Below is “Is it yours? Sign in”, for the same person on another phone or browser. The name doesn't show |
| A second Google account tries to use a connected invite | “This seat is taken.” The entries of that browser's trial stay until their date |
| The link is wrong, or its account was deleted | The page for people without an invite. If they had also written on another phone, those entries stay there until their date, and signing in there says “This seat is taken.” |
| A new Google account signs in without an invite | The page for people without an invite. We keep nothing about that account |

### Once the site is open to everyone

The last six rows above are for v0, which is only for friends. In v1, everyone who lives in Canada or the United States gets in:

- **Nobody needs an invite.** Everyone finds the box on the plate, and any Google account can keep a diary. “We’re testing with a few friends right now.”, “Sign-ups open later.” and “This seat is taken.” are gone.
- **Tapping a food puts it into the sentence.** It no longer tells a fact on the plate.
- **Each browser has three entries of its own.** Only [so many people](entries.md#limits) can start in one day.
- **An invite still brings the name tag and Zoe's line,** until the invite links go. If its seat is taken, the link shows the same table as everyone's, without the name.
- **Inside a chat app,** everyone is asked for Safari or Chrome before their first entry, and not only friends.

## Accounts

- v0 is only for friends with an invite. One invite link connects to one Google account. Without an invite nobody can write or make an account. Someone who has an account can sign in from any browser. In v1 [nobody needs an invite](#once-the-site-is-open-to-everyone).
- A trial of three entries comes before signing in. See [From trial to sign-in](#from-trial-to-sign-in).
- Signing in only works with Google (OAuth). There are no passwords and no email sign-up. Apple joins when there is an iPhone app.
- What someone wrote without an account is kept for seven days and then deleted.
- **Deleting an account.** The page first asks “Delete your diary and all 12 entries? This can’t be undone.”, with “Delete everything” and “Keep my diary”. The account, its entries and its invite leave the site at once, and the backups within seven days.
- You must be 18 or older, and confirm it before the first entry. v1 is open only to Canada and the United States.

## Home: a table of food

It uses the coloured version. The pictures are in [`design/screens/`](../design/screens/README.md), under `home/` and `invite/`.

- **Writing a meal:** type on the plate, or put a food on it and the sentence writes itself. Take the food off again and the word goes. A food you type jumps onto the plate by itself.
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

- **When it sits down:** with a name tag, tap “Sit down” or any food. Without an invite, it sits down by itself after about two seconds, and you can already type. If the seat is taken, or the page is open inside a chat app, it doesn't sit down.
- **Only show the card that Today will answer:** go by the first food in the sentence. A dish such as beef noodle soup counts as noodles. If the first food isn't on the table, such as tofu, no card shows. While the plate is still empty, picking up a food gives a glimpse of its question.
- **A card never covers words:** not the title, the box, the buttons, the name tag or the header. If there is no free space, it waits.
- **The questions are written beforehand.** There are 16, with the food facts under `content/`, and AI writes none of them. In v0, tapping a food without an invite shows the answer on the plate, with no card.
- **The moment from writing a meal to its question doesn't change.**
- If someone turned motion off in their system, the page starts already seated, and the light stays at the present time.
- **It fits in the window, so nobody has to scroll.** In a low window everything gets smaller together, down to three quarters. Only below that, such as on a phone held sideways, does it scroll.
