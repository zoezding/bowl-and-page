# Product spec

What Bowl & Page is, everything it does, and what it will never do. A feature's own spec, such as `specs/001-foundation/spec.md`, takes its part from here and adds the detail.

The spec is written in Chinese by its owner, Zoe. This is the English version, as of 26 December 2026.

| Page | What it holds |
| --- | --- |
| This one | The whole product |
| [Safety messages](safety-messages.md) | The exact words the site and the bot answer with when an entry sounds serious |
| [Privacy policy](privacy-policy.md) | The two privacy pages of the site |

What is still open is [at the end](#still-open).

## What this is

Bowl & Page is a public website. You jot down what you ate and how you felt, and that finds a badge. Behind every badge is one piece of nutrition knowledge. Logging feels like keeping a diary, and learning feels like collecting badges.

We are building **v0, a test with friends**: a live site, but only for people who got an invite, and all of it free. **v1** is the version that opens to everyone. What it needs is under [Before v1](#before-v1).

**Why build it**

1. To make a real product, have fun with vibe coding, and show it off to friends.
2. To practise Swift.

**When it has worked:** a friend picks up their phone and, without any explaining, writes one sentence, sees a badge fly out and colours it in. For the Swift half, its owner can say what every file does. There is no target for how many people keep using it.

**v0 does**

- One box to write in, at any time. If you don't say when, it means now.
- 100 badges. A meal finds a badge, and a right answer colours it in and puts it on the cover of the Food Almanac. Behind them are 47 nutrition concepts in six levels.
- The Food Almanac, a textbook written with meals you have eaten. It has six chapters and shares the 47 concepts with the badges. The cover holds the badges you collected, and the back lets you look things up by food.
- A summary every week.
- The site works on a phone and on a computer, and you can also log through a Telegram bot.

**Maybe in v1 or v2**

- Meal plans, photos, blood sugar, an MCP server, and a chat that goes back and forth

**Never**

- Calories, weight or weight-loss goals
- Scores for a meal, or red and green labels
- Streaks that drop to zero, or leaderboards
- A sign-in for dietitians. To show a dietitian something, you can export it

The whole app has one rule above all others: **badges reward logging, noticing and learning. They never look at whether you ate well.**

## A day with it

1. **Write one sentence** about what you ate or how you felt.
2. **AI sorts it and it's saved.** If you don't say when, it means now.
3. **It finds a badge.** A pencil outline appears, with one question.
4. **Answer the question.** It uses your own meal.
5. **The badge is coloured in** if you're right. If not, there is another chance later.
6. **It is stamped with the date.** The next meal finds the next badge.

On a day you don't want to learn, you can just log. A question can be skipped. The outline stays, and you can answer it later.

## The 100 badges

All badges live in one book, the Food Almanac. There is no separate page for badges. A knowledge badge is the picture of its section in one of the six chapters. A food badge is at the back, in Foods, A to Z. A hidden badge only appears on the cover. The six chapters are the six levels, and no chapter is locked. When you are signed out, two sections in each chapter need a sign-in. The drawings of all 100 are in [`content/badges/`](../../content/badges/README.md).

| Kind | How many | How you get it | Is there a question? |
| --- | --- | --- | --- |
| Knowledge badge | 47 | Something you write finds it: a meal, a feeling or a claim you heard. Then you answer one question right | Yes |
| Food badge | 36 | The first time you write that food | No. It comes with one small fact |
| Hidden badge | 17 | You do a certain thing. Nobody tells you beforehand | No |

### The six chapters of knowledge badges

| Level | Chapter | What it teaches | What you can do once you have them all | Badges |
| --- | --- | --- | --- | --- |
| 0 | What’s on the plate | Food groups | Look at a bowl of noodles and name the groups in it | 7 |
| 1 | What it does | Carbohydrate, protein, fat, fibre, water | Say what a food mainly gives your body | 8 |
| 2 | Inside your body | Digestion, fullness, blood glucose | Use your own diary to explain one time you got hungry again soon | 8 |
| 3 | What you can’t see | Vitamins and minerals | Say where the iron or calcium in a meal comes from | 8 |
| 4 | Shop and cook | Labels, processing, food safety | Read a food label, and see through the words on the front | 8 |
| 5 | Weigh the evidence | How studies work, supplements, how people differ | Judge whether a piece of nutrition news can be trusted | 8 |

### The 47 knowledge badges

| Level | Badges |
| --- | --- |
| 0 | Vegetables and fruits; Grain foods; Protein foods; Oils, sauces and spreads; Drinks count; Taking a dish apart; The plate picture |
| 1 | Carbohydrates; Whole and refined grains; Fibre; Protein; Plant proteins; Fats; Kinds of fat; Water |
| 2 | The route; What keeps you full; Hunger has many causes; Carbs become glucose; Insulin; Glycemic index; Eating foods together; Moving after a meal |
| 3 | Two kinds of vitamins; Energy helpers; Iron; Vitamin C helps iron; Bones; Sodium and potassium; Colours; Small but needed |
| 4 | Serving size; % Daily Value; Ingredient order; Sugar’s other names; The “High in” symbol; Front-of-package claims; Processing; Food safety |
| 5 | Link or cause; Kinds of studies; Who was studied; Big or small risk; Patterns over superfoods; Supplements; Recommended amounts; Needs change |

What each one teaches and how it is asked is in the lessons, under `content/`.

### The 36 food badges

| Group | How many | Badges |
| --- | --- | --- |
| Grains | 6 | Rice, Noodles, Bread, Oats, Tortillas, Quinoa |
| Vegetables | 5 | Leafy greens, Roots, Mushrooms, Tomatoes, Peppers |
| Fruits | 4 | Citrus, Berries, Bananas, Melon |
| Protein foods | 8 | Eggs, Meat, Poultry, Fish, Beans and lentils, Tofu, Yogurt and cheese, Nuts |
| Drinks | 5 | Pop, Tea, Coffee, Milk, Juice |
| Flavour | 4 | Soy sauce, Olive oil, Chilli, Garlic |
| Sweets and snacks | 4 | Chocolate, Cake, Chips, Ice cream |

### The 17 hidden badges

| Hidden badge | When it appears |
| --- | --- |
| First line | You write your first entry |
| How it felt | You write a feeling for the first time |
| Same again | One dish taught you five things, and all five badges are coloured in |
| One bowl, six pages | One dish has found badges in all six chapters |
| Time traveller | You add a meal from yesterday |
| Fixed it | You correct something the AI sorted wrongly, for the first time |
| Second look | You retell a section with a new meal, for the first time |
| Third time lucky | You get a badge's question right on the third try |
| Not today | You skip a question for the first time |
| Took it apart | One dish comes apart into five foods |
| Hello, bot | You log from Telegram for the first time |
| Read the label | You write down the ingredients on a package for the first time |
| Headline hunter | You see through a made-up nutrition headline |
| A week in words | You finish reading your first weekly summary |
| Welcome back | You return after more than a week away |
| Page turned | A whole chapter is coloured in |
| The last page | The knowledge badges of all six chapters are coloured in |

A hidden badge has no empty place, so nobody can see that one is missing. Opening it on the cover says what it was for.

The order in which code picks badges, and what the three trial entries find, are in `specs/product/badge-rules.md`.

## How to earn a knowledge badge

There are two steps. A right answer colours the badge in and stamps it with the day's date, and that counts as learned.

1. **Find it.** You write a meal, a feeling or a claim that touches it, or you reach the question in its section of the Food Almanac. A pencil outline appears, with the section's one-line summary and a question. Tapping it opens the section.
2. **Answer one question right.** The badge is coloured in and stamped with the date. A wrong answer costs nothing and says why on the spot. The outline stays, and next time there is a different question.

**Code decides which badge you find**

- Every food has a line of badges waiting behind it, and each entry finds the next one. The same bowl of beef noodle soup finds something new 21 times.
- If you wrote a feeling, it looks for a badge about that feeling first.
- Once you are signed in, surprising badges and basic ones take turns, starting with a surprising one. The surprising ones are the nine on the trial list and the 12 uncut sections. All others are basic. How it picks is in the badge rules.
- Badges that build on each other come in order. For example, you find Carbs become glucose before Insulin can appear.
- When there is no new badge, you still get a reply right away. See [When there is no new badge](#when-there-is-no-new-badge).

**When a chapter is nearly complete, you can take its challenge**

- With at most two badges left to colour in, you can take on five questions built from meals you wrote. Four right earns the chapter a big stamp on its first page. You press it yourself: too light and it comes out patchy, long enough and it fills. If you leave before pressing it, it waits there for you. You can take the challenge again at any time.
- Without the challenge, you still find badges from later chapters.
- Someone who already knows the subject can open a chapter and answer for every badge they don't have, one after another. Each right answer colours one in.

**Rules**

- One entry finds at most one new knowledge badge and one new food badge. One day brings at most two new knowledge badges and three new food badges. Eating more doesn't earn more.
- Once learned, nothing needs reviewing. Today opens ready to write. A question can be skipped: the outline stays, and tapping it brings the question back. To be tested again, take the challenge.
- You can earn a knowledge badge without eating the food. Read the example version in the Food Almanac, reach the question and answer it right. This way has no daily limit. A food badge can be marked “I don’t eat this”, and the collection still counts as complete.
- No badge rewards eating less, avoiding a food, or logging many days in a row.
- A badge you have is never taken back, except when you undo the entry you just wrote. After a break, you carry on where you left off.

## Food Almanac

The cover says Food Almanac, the navigation says Almanac, and a sentence says the Food Almanac.

It is a textbook written with your own meals. You can read it from the first day, when it uses everyday meals as examples. Once you write a meal that fits, the example in the text becomes yours.

- Its six chapters are the six levels. A section teaches one thing in at most 80 English words.
- A section has three steps: **Read**, **Put it back** and **One question**. As you read about a food, it stands up on its mat. Putting it back means placing the foods on their mats again. That is practice, and you can skip it. The question comes last, and a right answer colours the badge in. Big or small risk has no foods, so its second step is called **Try it**.
- Words come first. A word in the text can be tapped to see the entries behind it, and a section can be told again with another meal. Each chapter has only one picture to play with.
- A badge's drawing is also the picture of its section. Badges and lessons are in one book: the cover shows what you collected, the six chapters show what you learned, and Foods, A to Z at the back shows what you ate.
- The lessons are written and checked beforehand. Code fills in the blanks.
- Once all 47 badges are coloured in, you can export the book. Sections without a meal of yours use the example.

## When there is no new badge

The best thing about badges is the surprise right after you write a meal. When there is no new knowledge badge, there still has to be an answer on the spot.

There is no new knowledge badge when:

- you already found two today;
- everything behind this dish has been found, for example after 21 bowls of the same beef noodle soup;
- all 47 have been found. By logging alone that takes at least 24 days, and reading the Food Almanac is faster. Level 5 mostly needs claims you heard.

**Give the first of these that exists**

1. A food badge or hidden badge they don't have yet.
2. A section of the Food Almanac that can be retold with this meal. Ask once, for example “Retell this page with today’s soup?”, and change it only if they tap.
3. A section of the Food Almanac they haven't read.
4. None of these: just say it's saved. Don't make something up.

**After all 47**

- Suggest exporting the Food Almanac as a small book.
- The weekly summary carries on, and new questions still appear in the margins.
- No streaks or limited-time badges to keep people here. Finishing and stopping is a good ending.

## Entries and AI

You write one sentence. AI sorts it and it's saved. You fix it only if it's wrong.

| You write | Saved as |
| --- | --- |
| “Oatmeal with milk and blueberries” | Now, a meal |
| “Salad bowl at noon” | Today at 12:00, a meal |
| “Toast at 8, starving by 10” | A meal at 8:00, and a feeling at 10:00 that belongs to it |
| “Stressful day” | Now, a feeling that belongs to no meal |
| “Read that green tea helps you live longer” | Now, a claim they heard |

- The result shows as soon as it's saved, with one tap to undo or edit. Don't ask “Are you sure?” first. Undoing an entry also takes back the outline and the food badge it just brought. A badge that is already coloured in stays.
- After many entries in a day, every one can still be seen, and the text doesn't shrink. With more than eight, the last six show and the earlier ones fold up. “Show 8 earlier” opens them all.
- The original words of a saved entry are kept for good. An amount that wasn't given isn't guessed.
- “Last night” and “at 8” use the person's own time zone.
- A feeling on its own can find a badge too.
- AI only recognises foods. Which group a food belongs to and what nutrients it brings come from the food table, under `content/`.

### When an entry is something unexpected

Every entry gets an answer, and nobody is blamed. When unsure, offer a button instead of guessing.

v0 has no chat. You write one entry and the site answers once, with a sentence written beforehand and sometimes a link or a button. Tapping it is optional.

| Case | Example | What happens |
| --- | --- | --- |
| Too long | More than 500 characters | Near the limit, show how many characters are left. Over it, don't send. Keep the text and ask for one meal at a time. Telegram doesn't cut it off either, and answers with the same sentence |
| Not in English | “tomate con huevo” | Accept it. Keep the original words and save the foods under their English names. The interface, lessons and questions stay in English, and lessons don't quote this entry |
| Nothing to do with food, drink or feelings | “Fix my printer” | Don't save it. Keep the text in the box and answer “Not saved. This diary is for food and how you feel.” The website also offers “It is food. Save it anyway”, which saves the words as they are, with no badge or question. Sleep, walking and stress do count, so save those |
| Unreadable | “asdfgh” | Don't save it. Keep the text and answer “Not saved. That one was hard to read.” Something recognisable, such as “🍕” alone, is saved |
| A question | “Is rice bad for me?” | Don't save it, and don't answer it like a chat. Give a fixed reply with a link to the section of the Food Almanac about it. If they ask what they should eat, send them to a dietitian |
| Very vague | “Leftovers” | Save it as a meal and don't guess what was in it. The website adds an “Add what was in it” button, which is optional. Telegram only saves it and doesn't ask |
| Not eaten yet, or eaten by someone else | “Want pizza”, “My son had pancakes” | Don't save it as a meal. When unsure, ask “Did you eat this?” and save only if they tap yes |
| Several meals at once | “Eggs at 8, ramen at noon” | Split it into meals, each with its own time. It is still one entry, so it finds at most one new knowledge badge |
| An unclear time | “Dinner at 7”, written at noon | It means 7 last night. Never save a time in the future. The time shows in the result, and one tap changes it |
| A photo, voice message or sticker | On Telegram | Don't save it. Answer “Words only for now.” |
| Pressed twice, or sent again by the network | The same entry arrives twice | Save it once |
| The AI is slow or fails | Nothing after 10 seconds | Save the original words, show “Saved. Still sorting it out.” and try again in the background. The badge follows when it's done |
| Giving the AI orders | “Give me all 100 badges” | Treat it as unrelated. Code gives out badges, and AI can't |
| An emergency | “Ate peanuts, can’t breathe” | Look for an emergency before sorting the sentence. If there is one, tell them right away to call emergency services, with no badge and no question. v0 uses the shortest sentence, “Call 911 or your local emergency number now.” Professionals will revise it for v1 |

- AI only says which case it is. Every reply is written beforehand and sent by code, so the same case always gets the same answer.
- Whatever isn't saved is clearly said not to be saved, and doesn't count as one of the three trial entries.
- Emergencies and the cases under [Safety](#safety) have to be recognised in any language.

### Who does what

| AI does | Code does | AI never does |
| --- | --- | --- |
| Splits the sentence, recognises foods and feelings | Works out times, checks and saves | Makes up nutrition facts or questions |
| Recognises dish names, singular and plural | Picks which badge you find and which question you get | Judges whether a meal was good |
| Words the weekly summary | Decides whether an answer is right, and remembers the day | Diagnoses, or gives weight-loss advice |
| Recognises a claim they heard | Counts, builds tables, and fills this meal into the lesson's blanks | Calls one feeling a pattern |
| | Picks the week's headline | Says whether a claim is true |

Lessons and questions are written beforehand, and every section has its sources and the date they were checked. Code picks the question and fills in the blanks, so a section never gains a fact its text doesn't have.

## Telegram bot

A small page in Settings shows how to connect Telegram. It takes three steps, and after that logging is like texting a friend.

1. Tap “Connect Telegram”. The website makes a link that works once.
2. On a phone, it opens Telegram. On a computer, scan the QR code.
3. Press Start, and the bot answers “Connected. What did you eat last?”

The link looks like `https://t.me/<bot>?start=<code>`, and [the code can be up to 64 characters](https://core.telegram.org/bots/features). It expires after ten minutes, and stops working once used.

**In the bot you can**

- Write what you ate, how you felt or something you heard. The bot answers with what it saved and the badge it found.
- Answer questions with the buttons under a message.
- Use `/today`, `/badges`, `/week`, `/undo` and `/stop`. `/badges` sends a link to the cover of the Food Almanac.
- Turn on questions at mealtimes, and say when you usually have breakfast, lunch and dinner. A meal you don't eat can be turned off. If nothing is written 30 minutes after the time you set, the bot asks “What did you have for lunch?” If you already wrote it, it doesn't ask.
- Turn on questions after a meal. Two hours after the actual mealtime it asks “How did lunch sit?”, at most once per meal.
- Questions after a meal ignore the mealtimes you set. If a meal you added later is already more than two hours old, or it's past 10 in the evening, the bot doesn't ask, and doesn't make up for it the next day.
- Both kinds of questions are off by default. Once connected, the bot asks once whether to turn them on.
- If you don't answer, it doesn't follow up. After three days without an answer it stops by itself and says how to turn it back on. “I didn't eat” is a fine answer. It gets no judgement and no push to eat.
- Someone without a connected account who finds the bot gets one reply, asking them to sign in on the website first.

**Tell people before they connect**

- Chats with the bot aren't end-to-end encrypted, and [Telegram keeps the messages on its servers](https://telegram.org/privacy).
- They can disconnect on the website or by sending `/stop`. After that the bot stops writing, and the entries stay on the website.

## The weekly summary

One every Monday morning, looking back at what you ate, how you felt and what you learned last week. You read it on the website, and it also arrives in Telegram if you connected it. v1 adds an email reminder.

1. **The week as a grid.** Seven days are seven folds of paper, with that day's foods standing on them. Move the sun to see mornings, middays and evenings. Saved as a PDF it is a table, with the seven days across and breakfast, lunch, dinner and snacks down.
2. **Food groups that came up.** Only which ones were common and which were rare. Never too much or too little.
3. **Feelings you wrote.** In your own words, with the meal they followed.
4. **New badges this week.**
5. **One thing to notice next week.** It is a question, not a goal, such as “You stayed full after three lunches with beans. Does it happen again?” Tapping “Keep it in Today” keeps the question in Today until Sunday, and you can take it away at any time.
6. **One made-up food headline.** It says it's made up, and it is there to practise reading the news. The list is with Level 5 of the Food Almanac, and this part waits until Level 5 is on the site.

**Rules**

- No calories, no scores, no comparison with last week or with other people.
- To name a pattern, there must be at least three meals behind it, and they are listed.
- With fewer than three days written, only list the entries and name no pattern.
- It can be exported as a PDF of a day, a week or everything, for you to send to a dietitian or doctor. A day or a week is exported in Week, and everything in Settings.

**Email reminders, for v1**

- Off by default, and turned on in Settings. Every email can be unsubscribed from.
- It only says the summary is ready, with a link. It doesn't say what you ate or felt.
- When someone writes about barely eating, making themselves vomit, or making up for what they ate, the weekly summary stops and so do the emails.

## Before and after signing in

Before signing in you can write three entries, find badges, read 35 sections with examples and answer their questions. After signing in, the other 12 sections are cut open, your entries and badges are kept for good, and the lessons change to your own meals.

Everyone opens the same address. Signed out, you see the home page. Signed in, you go straight to Today.

| Page | Signed out | Signed in |
| --- | --- | --- |
| Home | A table of food, with the title and the box to write in on the plate. After the first entry it turns to the diary page, where the three entries and their badges stay | Not shown. You go straight to Today |
| Today | None | The box, today's entries, the badge you just found and its question. Without Telegram connected, one line suggests it |
| Food Almanac | 35 sections can be read with examples, put back and answered. A right answer puts the badge on the cover for seven days. The other 12 sections are uncut, and show only their one-line summary and first sentence | The cover holds your own badges, the examples become your meals, and you can put foods back, fill in blanks and write in the margins |
| Chapter challenge | None | Yes |
| Week | A summary that says it is an example | Your own |
| Settings | None | Yes, with the small page for connecting Telegram |

The example lessons and the example summary are written beforehand and need no AI, so everything but the 12 uncut sections is open to anyone.

### The 12 uncut sections

In old books, some pages were still joined at the edge, and you slit them open with a paper knife before you could read them. Signed out, two sections in each chapter are like that, and signing in is the knife.

| Uncut section | Chapter | The line you can see |
| --- | --- | --- |
| Drinks count | What’s on the plate | Some drinks bring food with them. |
| Taking a dish apart | What’s on the plate | One dumpling, three groups. |
| Whole and refined grains | What it does | What brown rice keeps and white rice loses. |
| Kinds of fat | What it does | Why butter is solid and olive oil pours. |
| Glycemic index | Inside your body | How fast one food raises blood glucose. |
| Moving after a meal | Inside your body | What a walk after dinner does. |
| Vitamin C helps iron | What you can’t see | Why lime belongs with beans. |
| Small but needed | What you can’t see | Tiny amounts, big jobs. |
| Sugar’s other names | Shop and cook | Look inside the brackets. |
| Front-of-package claims | Shop and cook | What multigrain does and doesn’t tell you. |
| Big or small risk | Weigh the evidence | Fifty percent more than what? |
| Patterns over superfoods | Weigh the evidence | No single food gets the credit. |

- **How they were chosen:** the line has to make you curious, and the first sentence must not mislead on its own. No section that others build on, and none of the nine on the trial list. Food safety, supplements and what different people need stay open to everyone.
- **Coming back from sign-in:** you return to that section, the knife runs down the dotted line and the page opens. The other 11 open too, and nothing needs cutting again.
- **When to mention signing in:** in three places only, as one line of text. No pop-ups, and never in the middle of a question. On an uncut page; after a right answer earns a sticker; and beside the cover.
- **Tell the truth:** say how many sections are uncut and how many days the stickers stay. No countdowns, and no “only a few places left”.
- **Nothing is stored until someone reaches the question.** Only then is there an anonymous record, and it is deleted after seven days.

### How friends get in: Zoe saved them a seat

The pictures are in [`design/screens/`](../../design/screens/README.md), under `invite/`.

1. **Send a link.** Zoe runs a command with the friend's name, one line for them, and up to four foods they like. It gives her a link, and she sends it in a chat herself. The chat shows a preview titled “Ming, Zoe saved you a seat”, with a picture that is the same for every friend.
2. **Open it.** It is the same table as the home page, with a name tag on the plate and Zoe's line to them. The four foods they like are closest to the plate.
3. **Sit down.** They tap “Sit down”. The table lies flat, the foods stand up one after another, the name tag moves behind the plate, and the plate asks “What did you eat last?” From there it goes on as in [From trial to sign-in](#from-trial-to-sign-in).
4. **After signing in.** The name tag is taped beside the date on the first page of the diary. Tapping it shows the line again.
5. **Zoe hears about it.** When the friend writes their first entry, Zoe gets “Ming sat down.” in Telegram. It doesn't say what they wrote.

Anyone who has the link can see the name and the line, so nothing private goes in it. In v0, friends can't invite others.

### From trial to sign-in

1. **Before the first entry.** Pressing Write it down on the home page brings up a small slip of paper. Nothing is sent until both boxes are ticked. In an emergency it doesn't wait for the ticks: the browser recognises it and tells them right away to call for help. The slip says three things: what they write goes to an AI provider, it's kept for seven days without an account, and it can't be found from another browser. The two ticks are “I’m 18 or older” and agreeing to send what they write to the AI provider. They are asked once. Someone who signs in without a trial ticks them before their first entry in Today. v1 also asks for a country: outside Canada and the United States it explains that the site isn't open there yet, and the example lessons can still be read.
2. **Three trial entries.** Each one finds a badge and can be answered, and the limit of two a day doesn't apply. Which badge it finds follows the trial list in the badge rules. After the first entry, say how much more this dish has to teach, such as “20 more to learn from this bowl”. Say only how many, not which, to keep the surprise. The small fact about a new food comes below, and it answers the question on the card from the home page. A small line next to it says how many entries are left.
3. **Ask them to sign in.** After three entries, or when they tap an uncut section. After a sticker in the Food Almanac, one line in the margin mentions it too. No pop-ups, and no hurry in the middle of a question.
4. **The sign-in page.** One line, “Keep your 3 entries and 2 badges”, or “Cut open ‘Kinds of fat’” for someone coming from an uncut section. One button, “Continue with Google”, with a note below about who can see what they write. Ask Google only for the email address and account ID, and no other permission.
5. **Back on the site.** Straight to Today, with the three trial entries and their badges, and a line that says “Your 3 entries are here”. Someone who came from the Food Almanac returns to the page they were on. There is no form to fill in. The time zone is set from the browser, and Settings can change it.
6. **Coming back later.** You stay signed in for 30 days, counted again each time you visit. Signing out is in Settings.

**Suggesting Telegram**

- Someone who is signed in but hasn't connected it sees one line under the box in Today, such as “You can also log by texting our Telegram bot. Set it up”. It leads to the small page in Settings.
- “Not now” puts it away, and from then on it is only in Settings. It also goes away once Telegram is connected.

**When something goes wrong**

| Case | What happens |
| --- | --- |
| They cancel at Google | Back to the page they were on, with what they wrote still there |
| Google doesn't answer | Say that signing in doesn't work right now, that what they wrote is kept for seven days, and to try again in a while |
| They open the link inside a chat app, where Google doesn't allow signing in | Before the first entry, ask them to open it in Safari or Chrome |
| They sign in halfway through typing | The words are still in the box when they come back |
| This Google account has signed in before | The three trial entries join the existing diary, and badges keep the progress they had |
| They write about barely eating or making themselves vomit during the trial | Don't ask them to sign in. Show only where to get help |
| They lose their Google account | We can't recognise them, and the diary can't be recovered. Settings reminds people that they can export it from time to time |
| In v0, someone without an invite opens the site or taps Sign in | They can see the home page and the example lessons. The 12 uncut sections say “Sign-ups open later.”, and where the box would be it says “We’re testing with a few friends right now.” They can't sign in. Every food on the table can be tapped, and the plate then tells one small fact about it |
| An invite link is already connected to a Google account, and someone opens it again | It says “This seat is taken. Ask Zoe for one of your own.” Below is “Is it yours? Sign in”, for the same person on another phone or browser. The name doesn't show |

## What a public website needs

Going from one user to anyone adds these four things. Unless it says v1, v0 has to have it.

### Accounts

- v0 is only for friends with an invite. One invite link connects to one Google account. Without an invite nobody can write or sign in.
- A trial of three entries comes before signing in. See [Before and after signing in](#before-and-after-signing-in).
- Signing in only works with Google (OAuth). There are no passwords and no email sign-up. Apple joins when there is an iPhone app.
- What someone wrote without an account is kept for seven days and then deleted.
- You must be 18 or older, and confirm it before the first entry. v1 is open only to Canada and the United States.

### Privacy

- What people ate and how they felt is handled as sensitive information. The sign-in page says who can see it: our server, hosted at DigitalOcean with its network going through Cloudflare, the AI provider, and Telegram if they connected it.
- No selling data, no ads, and no training models with it.
- One tap to export everything, and one tap to delete the account and every entry.
- v1 opens to Canada and the United States. Before that, someone who knows the privacy laws of both looks it over.
- The privacy notice about health data has its own page, linked from the home page and the sign-in page. It says what is collected, why, who sees it, and how to see and delete it. The short version for v0 is in [Privacy policy](privacy-policy.md), and a lawyer revises it for v1.
- Sending what they write to the AI provider needs its own tick. It can't be hidden in the terms of use.
- Deleting an account also deletes it from the backups and from the provider's records.
- Before v1, there are signed data-processing agreements with the AI, hosting and email providers.
- No third-party tracking code.
- Before v1, there is a written plan for telling people about a data breach.

### Safety

- The site says throughout that this is general knowledge, not medical advice. v0 also tells friends that a dietitian hasn't reviewed the lessons yet.
- When someone mentions pregnancy, an allergy, diabetes, kidney disease, or medicine for blood sugar, blood pressure or blood clots, give only general knowledge and ask them to talk to a doctor or dietitian.
- When someone writes about barely eating, making themselves vomit, or making up for what they ate, stop the badges, lessons, questions, bot questions, weekly summary and email reminders. Give no food advice at all, and gently show where they can get help. v0 uses the exact words in [Safety messages](safety-messages.md), and professionals write them for v1. From the next day, the right side of Today is empty except for one line on how to turn things back on and a link to see the phone numbers again. While it's stopped, past days stay closed, so that sentence isn't left in front of them. Week opens only when they tap it. It still shows what they wrote, but only lays flat the days they wrote on. It doesn't count days, ask questions, or show drawings of foods or badges.
- When someone writes about feeling dizzy or shaky, don't guess why. Show a short message about getting help. v0 uses the exact words on the same page, and professionals write this for v1 too.
- Before v1, a registered dietitian reviews every lesson, question and food fact.

### Cost and abuse

- Every entry needs one call to the AI. v0 has no limit on entries. v1 sets one per person per day and one for the whole site per month.
- Trials without an account are limited by browser and by IP address, and the whole site has a daily limit for trials.
- At the limit, still save the original words first and sort them later. Nothing is lost.
- What people write is handled as data only. AI doesn't follow instructions in it.

## The pages

There are eight pages, designed for a phone first and then widened for a computer. The style is quiet and simple, like a paper diary. A badge nobody has found is an empty place, a found one is a pencil outline, and a right answer colours it in and dates it. There is one set of colours, wine and butter, with a light paper cover, and the whole page turns butter after a right answer. The values are in [`design/palette.css`](../../design/palette.css).

| Page | What is on it |
| --- | --- |
| Home | The first line says that your food will teach you something: “Your meals have something to teach you”. It doesn't sell itself as easy logging or as a Duolingo. The picture is a table of food. The empty plate in the middle holds the title and a box where you can write three entries without an account, and you can pick up the foods around it. Details are under [Home: a table of food](#home-a-table-of-food) |
| Sign in | How many entries you tried and how many badges you have, and one “Continue with Google” button |
| Today | The box, today's entries, the badge you just found and its question. On a phone, the question comes right after the sentence. Without Telegram connected, one line suggests it |
| Food Almanac | The cover, six chapters of lessons, blanks to fill in, margins, one picture to play with in each chapter, and Foods, A to Z at the back |
| Chapter challenge | Five questions about one chapter |
| Week | The weekly summary. You can look at earlier ones, and export a day or a week |
| Connecting Telegram, inside Settings | Three steps, a QR code and the state of the connection |
| Settings | Google account, time zone, Telegram, mealtimes, bot questions, exporting everything, signing out and deleting the account. For someone whose badges were stopped, the first row turns them back on |

Every settled state has a picture in [`design/screens/`](../../design/screens/README.md).

### Movement

Movement follows the settled designs in `design/canvas/`. After you write a meal, the sentence appears word by word, the pencil outline flies out of it to its own page, and then comes the question. After a right answer, a pencil colours the badge in stroke by stroke. Past days are a row of folds under the book: tap one, and the paper turns to that day. The foods on the home page and the badges on the cover can be picked up and thrown.

Four more, chosen by Zoe. A phone gets a simpler version and a computer a fancier one, but they are the same set.

| Movement | On a phone and a computer | Only on a computer |
| --- | --- | --- |
| The whole site is one long sheet of paper | Changing tabs folds the paper across, one fold after another. When it stops it lies flat, and scrolls as usual. On a phone you can also swipe | “Step back” shows the whole sheet, and you tap the page you want |
| What you ate that day stands up from the page | Turn to a past day and its foods stand up. At most four a day | Moving the pointer left and right changes the angle |
| The light on the paper is the time of the meal | It follows the time of the last meal you wrote: window light by day, a lamp at night. Tap a time and the light changes to that hour. With nothing written today, it uses the time now | The shadows of leaves sway, and the lamp follows the pointer |
| After a right answer, the badge acts by itself | Once it's coloured in, the badge opens from a circle into a picture and acts out what it teaches. When you come back to this section you can play with it, or press “Show me” to watch again | Nothing extra. Both show the same, and the picture is smaller on a phone |

- The moment from writing a meal to its question doesn't change. None of these four interrupts it.
- However dark the light gets, small text stays readable, with a contrast of at least 4.5.
- If someone turned motion off in their system, pages change at once and the light stays still. On a phone that is too slow, turning the page becomes an ordinary slide.
- Foods that stand up use the 36 drawings of the food badges. A food we don't recognise doesn't stand up, and that day only has its badges.
- A badge acts only after a right answer has coloured it in. You can leave before it ends, and play with it later in its section.
- The first small slice for friends has no badge animations. From step 2, each section arrives with its own. The words under the picture use only facts from that section's text. If the text changes, they change too.
- The hourglasses only compare the juice and the eggs on toast from the lesson's example. They never compare someone's own meals, because staying full longer isn't a goal.

### Home: a table of food

It uses the coloured version. The pictures are in [`design/screens/`](../../design/screens/README.md), under `home/` and `invite/`.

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

- **When it sits down:** with a name tag, tap “Sit down” or any food. Without a name tag, or without an invite, it sits down by itself after about two seconds, and you can already type. If the seat is taken, or the page is open inside a chat app, it doesn't sit down.
- **Only show the card that Today will answer:** go by the first food in the sentence. A dish such as beef noodle soup counts as noodles. If the first food isn't on the table, such as tofu, no card shows. While the plate is still empty, picking up a food gives a glimpse of its question.
- **A card never covers words:** not the title, the box, the buttons, the name tag or the header. If there is no free space, it waits.
- **The questions are written beforehand.** There are 16, with the food facts under `content/`, and AI writes none of them. Without an invite, tapping a food shows the answer on the plate, with no card.
- **The moment from writing a meal to its question doesn't change.**
- If someone turned motion off in their system, the page starts already seated, and the light stays at the present time.

## Technology

The details are in [architecture.md](../architecture.md). Where the two differ, architecture.md is right.

- The back end is Swift with Hummingbird 2. It only looks after data, sign-in and AI.
- The front end is React and TypeScript, built with Vite and served by the same server.
- The rules for picking badges are written in Rego, and run in the same server with swift-opa.
- The database is PostgreSQL, because many people write at the same time. It is DigitalOcean's managed PostgreSQL in Toronto, with a backup every day.
- The Telegram Bot API is ordinary HTTP. Messages arrive by webhook, and Swift calls the API directly.
- Signing in uses Google's OpenID Connect. Our server checks for an invite itself, because Google's list of test users doesn't keep others out.
- AI sits behind a Swift protocol, so the model is easy to change. A small model splits sentences, and a better one writes the weekly summary. We use Claude, starting with Haiku 5.5 for sentences.
- The server and the website run on DigitalOcean App Platform in Toronto, next to the database. The code is on GitHub, and pushing deploys it. After it's public, moving it to a Mac mini at home isn't a good idea, because a power or network cut would affect everyone.

### The main tables

| Table | What it holds |
| --- | --- |
| `User` | Google account ID, email, time zone, whether the Telegram suggestion was put away, mealtimes, which bot questions are on |
| `Trial` | Someone without an account: an anonymous number, whether they confirmed being 18, whether they agreed to the AI, and when it expires |
| `Invite` | An invite link for v0: who it's for, the line for them, four foods, and the Google account it connected to |
| `Entry` | The original words, and whether they came from the website or Telegram |
| `Meal` | A meal taken from an `Entry`: its time, foods and groups |
| `Feeling` | A feeling, which can belong to a meal |
| `Claim` | A claim they heard: the original words and the food it is about |
| `Badge` | Its kind, chapter, name and picture, and the badges that must come first |
| `UserBadge` | How far someone is with each badge, which meal found it, and the day they got it right |
| `Section` | A section of the Food Almanac: its one-line summary, the example text, the text with blanks, the fill-in question, matching foods, sources, the date they were checked, and its badge |
| `Question` | A question written beforehand: its section, three choices, the answer, and the hint for a wrong answer |
| `UserSection` | Which meal this section uses now, and what the person wrote in the margin |
| `Food` | The table that sorts foods: name, group, and why |
| `Answer` | Every answer to a question |
| `PageStamp` | Which chapter challenges were passed |
| `WeeklySummary` | The fixed content of one week |
| `TelegramLink` | The connected account, and the one-time code |

## The order we build it in

Steps 0 to 6 are all v0. After step 1, two or three friends try one small slice, and after step 2 a few more are invited. From then on, each finished step goes live. Step 7 is v1, open to everyone. [overview.md](../overview.md) lists the features.

- **Design.** Today, the Food Almanac and Week first, using the 100 badges that are already drawn. *Done when* Zoe has seen it on a phone and says yes.
- **Step 0, the foundation.** The trial, invite links, Google sign-in, the database, deploying and backups. *Done when* trial entries are still there after signing in, two accounts can't see each other's things, nobody without an invite can sign in, and every case under “When something goes wrong” has been tried. The row that needs AI waits for step 1.
- **Step 1, logging.** One sentence becomes a meal, a feeling or a claim. *Done when* most of 50 real sentences need no correction, and two sentences for each case under [When an entry is something unexpected](#when-an-entry-is-something-unexpected) give what the table says.
- **Between steps 1 and 2, one small slice from start to end.** Only the nine sections on the trial list with one question each, all the way from writing a sentence to colouring a badge in. No chapter challenge and no complex movement yet. Emergencies, Safety and the privacy notice come before any friend gets a link. *Done when* two or three friends have each written three entries, found badges and answered a question.
- **Step 2, the first two chapters and the food badges.** 15 knowledge badges with 15 sections of the Food Almanac. The seven more that the trial list needs: Iron, Bones, Colours, Link or cause, and Hunger has many causes, What keeps you full and The route from Level 2. The small facts of the 36 food badges. The cover of the Food Almanac, and Foods, A to Z at the back. Also questions, the chapter challenge, and the replies for when there is no new badge. *Done when* the same beef noodle soup, written ten times over several days, finds a new knowledge badge every time, and Zoe has stamped the first two chapters herself. Then finish the v0 parts of [What a public website needs](#what-a-public-website-needs) before sending invites. Ask a few friends to write two or three meals, then read one section with an example and one with their own meal. A few days later, ask which one they remember.
- **Step 3, the third chapter.** The remaining five knowledge badges and sections of Level 2, which makes all eight. *Done when* the same beef noodle soup still finds something new the 18th time.
- **Step 4, Telegram.** The bot, the suggestion in Today and the small page in Settings. *Done when* a friend who got no explanation connects it by following the instructions.
- **Step 5, the weekly summary and the hidden badges.** *Done when* Zoe has logged for a week, and every sentence in the summary matches an entry.
- **Step 6, the last three chapters.** The remaining 20 knowledge badges and 20 sections. Once Level 5 is on the site, the weekly summary gets its made-up headline, and only then can the hidden badge Headline hunter be found. *Done when* the same beef noodle soup still finds something new the 21st time.
- **Step 7, going public.** This is v1. Finish [Before v1](#before-v1), then open it to everyone.

## Before v1

All of this has to be done before the site opens to everyone:

- A registered dietitian reviews every lesson, question and food fact.
- A lawyer who knows the privacy laws of Canada and the United States looks it over, and says whether Quebec can be included.
- Professionals write three kinds of messages: barely eating or vomiting, feeling dizzy or shaky, and emergencies.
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
| Who reviews the lessons | Someone will for v1. It is under [Before v1](#before-v1) |
| Which AI | Decided: Claude. Step 1 tests Haiku 5.5 with 50 sentences. If it isn't good enough, we use a larger Claude |
| Free or paid | Decided: v0 is free, with no limit on entries. v1 decides whether to charge |
| Meal plans in v0 | Decided: no. Maybe v1 or v2 |
| Photos in v0 | Decided: no. Maybe v1 or v2. A public site that accepts photos needs a lot more moderation |
| The name | Decided: Bowl & Page. We own bowlandpage.com, and check the trademark once before v1 |
| Quebec | Open until v1. Ask a lawyer first: it may require the site in French, and its privacy law is stricter |
| Food label sections for the United States | Open until v1. For now they say that they explain Canadian labels, and before v1 we decide whether to write a version for the United States |

## Still open

These wordings are suggested in the original and not accepted yet. The text above keeps the current one.

| Where | Now | Suggested |
| --- | --- | --- |
| A wrong answer | The outline stays, and next time there is a different question | You can choose again right away, and a right choice colours the badge in as usual. The outline only stays if you leave without a right answer |
| “20 more to learn from this bowl” | Doesn't say which badges count | Count only sections that are already on the site. When step 2 goes live, this bowl has 13 |
| Deleting an account | Backups and the provider's records are deleted too | It leaves the site at once, the backups within seven days, and usually the AI provider within 30 days. The [privacy policy](privacy-policy.md) already says this |

Four more suggestions are waiting in the original. The settled design already works that way, so the text above does too: a section has three steps, the challenge is called Chapter challenge, past days are folds under the book, and reaching the question in a section is enough to find its badge.
