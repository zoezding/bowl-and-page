# Canvas

The code behind the settled designs: 196 boards from the design canvas, one file each. Use it to look up sizes, timings and movement when the picture isn't enough. None of it is part of the site.

## How to read it

Most boards are a few lines long. They open one of the files below in one state. For example, `Book-Web-Wrong.dc.html` opens `Book-Web.dc.html` with `moment: 'wrong'`.

| File | What is drawn there |
| --- | --- |
| `Book-Web`, `Book-Phone` | The whole site. Every page and every state |
| `Day-Web`, `Day-Phone` | The two halves of Today and of Sign in |
| `Notes-Web`, `Notes-Phone` | The Food Almanac: cover, chapters, sections, foods |
| `Act` | The 47 badge animations |
| `Seat-Web`, `Seat-Phone` | Home and invites, with the table of food |
| `Week-Web`, `Week-Phone` | Week |
| `Move-Web`, `Move-Phone` | Turning pages, and light on the paper |
| `Stamp` | The stamp of a finished chapter |

- The boards run inside the design tool. They won't open on their own, because the tool's own script, `support.js`, isn't ours to copy.
- `/_blob/<id>` is a picture. [`pictures.json`](pictures.json) says which file each id is.
- `data-props`, near the end of a file, lists the states it can show.

## Names in the code

What the pages do is in the [handoff](../handoff.md). This is where to find it.

| Part | File | Names |
| --- | --- | --- |
| A section, left page and right page | `Notes-*` | `LES`. `MAP` has the mats, what stands on them, and which sentence talks about it. In the template the left page is `lf` and the right page `rt`. States: `read` as it opens, `ask` after a wrong answer, `right`, `rest` once it is finished, `put`, `putheld`, `putmiss`, `putdone`, and other sections in `askfood`, `route`, `risk`, `riskput`, `salt` |
| A badge in pencil or in colour | `Notes-*` | `badge`. `lit` is coloured in, `due` means a meal brought its question and it is still open |
| The line about their own meal | `Notes-*` | `lately` picks the entry, `had` is the line |
| Later: a meal dragged into the text | `Notes-*` | `MEAL`. `FIT` has the blanks and what fits, `MINE` the texts told with their own meals. Only on when `later` is |
| The green that rubs off | `Notes-*` | `RUB`. `GREEN` has the sentence it covers |
| The contents | `Notes-*` | `book` has the folds and their pages, and `sd` is the strip in the template. `--uf` says how far a chapter is unfolded. State on a phone: `contents` |
| The badge that flies to the contents | `Notes-Web` | `FLY`. `flying` is its badge until it lands |
| Turning to another chapter | `Notes-*` | `TURN` |
| A badge that acts by itself | `Act`, called from `Notes-*` | `acting` and `fresh` |
| Turning to a past day | `Day-*` | `TURN`. State: `past` |
| The question kept from last week | `Book-*` | States: `keep`, `keepdone` |
| Help messages, and badges stopped | `Book-*` | States: `helpeat`, `helpdizzy`, `helpout`, `paused`, `pausedset` for Settings and `pausedweek` for Week. In `Week-*` the last one is `rest` |
| Nothing new in this entry | `Book-*` | States: `food` for a food badge, `onward` for the next page of the book |
| Signing in from the Food Almanac | `Book-*` | State: `signbook` |
| The table of food | `Seat-*` | `Stage`. `SEATS` is where each food stands, `RIM` the places on the edge of the plate, `ASK` the 16 questions, `lead` which question shows, `ALSO` the words it knows |
| An invite | `Seat-*` | `guest` is the name, `line` Zoe's line, `near` the four foods, `taken` a seat that's taken, `hold` a chat app's own browser. In `Book-*` the states are `seat`, `taken` and `seated` |
| The stamp of a chapter | `Stamp` | |
| The light | `Move-*` | `Seat-*` has the same code and a few lines more, for the table lying flat |

- **`Notes` is the Food Almanac.** The files kept its old name, and so did the address `#notes`.
- **`Book-*` calls the other files.** It has a copy of the lessons, and only uses the names and the pictures in it.
- **The state `review` in `Book-*` is old.** Nothing needs reviewing any more. Don't build it.
- **`-Web` and `-Phone` are copies.** Where both hold the same code, the site needs one component.
- **For later: on the boards, 17 of the 22 sections can swap a meal.** *Whole and refined grains* and *Bones* can't, only because the sample diary has too few foods for them.

## Before you use this code

It was written to try ideas, not to ship. Take the behaviour, sizes and timings from it, and write it again in TypeScript. These have to survive:

- With reduced motion turned on, the end state shows at once.
- Everything you can drag also works from the keyboard and with a tap.
- Small text keeps a contrast of 4.5 to 1, in any light.
- A drawing loop stops when nothing moves.

The words in the boards are samples. Lessons, questions and fixed messages come from `content/`.

## Which board shows what

The boards with a picture are listed in [`screens/`](../screens/README.md). `W` is the web board and `P` the phone board.

| Picture | W | P |
| --- | --- | --- |
| `home/day` | `Site-Web` | `Site-Phone` |
| `home/no-invite` | `Seat-Web-Shut` | `Seat-Phone-Shut` |
| `home/no-invite-food` | `Seat-Web-Fact` | `Seat-Phone-Fact` |
| `home/not-saved` | `Seat-Web-Stray` | `Seat-Phone-Stray` |
| `home/elsewhere` | `Book-Web-Elsewhere` |  |
| `invite/in-chat` |  | `Seat-Chat-Phone` |
| `invite/link-preview` | `Seat-Preview` |  |
| `invite/name-tag` | `Seat-Web` | `Seat-Phone` |
| `invite/name-tag-night` | `Feast-Web-Night` | `Feast-Phone-Night` |
| `invite/no-name` | `Feast-Web-Open` |  |
| `invite/seated` | `Seat-Web-Ask` | `Seat-Phone-Ask` |
| `invite/taken` | `Seat-Web-Taken` | `Seat-Phone-Taken` |
| `invite/in-chat-app` |  | `Seat-Phone-Inapp` |
| `invite/first-page` | `Seat-Page-Web` | `Seat-Page-Phone` |
| `invite/bot-message` |  | `Seat-Bot-Phone` |
| `sign-in/after-trial` | `Book-Web-Signin` | `Book-Phone-Signin` |
| `sign-in/no-trial` | `Book-Web-Returning` | `Book-Phone-Returning` |
| `sign-in/cancelled` | `Book-Web-Cancelled` | `Book-Phone-Cancelled` |
| `sign-in/google-down` | `Book-Web-Down` | `Book-Phone-Down` |
| `sign-in/from-almanac` | `One-Web-Out-Sign` | `One-Phone-Out-Sign` |
| `today/trial-first` | `Book-Web-One` | `Book-Phone-One` |
| `today/trial-full` | `Book-Web-Three` | `Book-Phone-Three` |
| `today/first-sign-in` | `Book-Web-Landed` | `Book-Phone-Landed` |
| `today/no-trial` | `Book-Web-Fresh` | `Book-Phone-Fresh` |
| `today/empty` | `Book-Web-Empty` | `Book-Phone-Empty` |
| `today/question` | `Book-Web-New` | `Book-Phone-New` |
| `today/wrong` | `Book-Web-Wrong` | `Book-Phone-Wrong` |
| `today/right` | `Book-Web-Right` | `Book-Phone-Right` |
| `today/skipped` | `Book-Web-Skip` | `Book-Phone-Skip` |
| `today/three-choices` | `Book-Web-Few` | `Book-Phone-Few` |
| `today/food-badge` | `Book-Web-Food` | `Book-Phone-Food` |
| `today/feeling` | `Book-Web-Feeling` | `Book-Phone-Feeling` |
| `today/claim` | `Book-Web-Heard` | `Book-Phone-Heard` |
| `today/next-page` | `Book-Web-Onward` | `Book-Phone-Onward` |
| `today/past-day` | `Book-Web-Past` | `Book-Phone-Past` |
| `today/past-day-edit` | `Book-Web-Pastfix` | `Book-Phone-Pastfix` |
| `today/week-question` | `Book-Web-Keep` | `Book-Phone-Keep` |
| `today/week-question-after` | `Book-Web-Keepdone` | `Book-Phone-Keepdone` |
| `today/vague` | `Book-Web-Vague` | `Book-Phone-Vague` |
| `today/not-eaten` | `Book-Web-Unsure` | `Book-Phone-Unsure` |
| `today/unrelated` | `Book-Web-Unrelated` | `Book-Phone-Unrelated` |
| `today/a-question` | `Book-Web-Question` | `Book-Phone-Question` |
| `today/hard-to-read` | `Book-Web-Hard` | `Book-Phone-Hard` |
| `today/slow` | `Book-Web-Late` | `Book-Phone-Late` |
| `today/emergency` | `Book-Web-Urgent` | `Book-Phone-Urgent` |
| `today/hard-time` | `Help-Web` | `Help-Phone` |
| `today/hard-time-signed-out` | `Help-Web-Out` | `Help-Phone-Out` |
| `today/hard-time-next-day` | `Help-Web-Next` | `Help-Phone-Next` |
| `today/dizzy` | `Help-Web-Dizzy` | `Help-Phone-Dizzy` |
| `today/night` | `Move-Web-Night` | `Move-Phone-Night` |
| `today/step-back` | `Move-Web-Back` |  |
| `food-almanac/cover` | `Notes-Web` | `Notes-Phone` |
| `food-almanac/cover-hidden-badge` | `Book-Web-Badgehid` | `Book-Phone-Badgehid` |
| `food-almanac/cover-full` | `One-Web-Full` | `One-Phone-Full` |
| `food-almanac/chapter` | `Notes-Web-Chapter` | `Notes-Phone-Chapter` |
| `food-almanac/contents` |  | `Notes-Phone-Contents` |
| `food-almanac/chapter-new` | `Book-Web-Notechap` | `Book-Phone-Notechap` |
| `food-almanac/chapter-bowl` | `Notes-Web-Figure` | `Notes-Phone-Figure` |
| `food-almanac/section-new` | `Book-Web-Notenew` | `Book-Phone-Notenew` |
| `food-almanac/section-open` | `Notes-Web-Read` | `Notes-Phone-Read` |
| `food-almanac/section-point` | `Notes-Web-Point` | `Notes-Phone-Point` |
| `food-almanac/section-put-back` | `Notes-Web-Put` | `Notes-Phone-Put` |
| `food-almanac/section-put-back-wrong` | `Notes-Web-Miss` | `Notes-Phone-Miss` |
| `food-almanac/section-wrong` | `Notes-Web-Ask` | `Notes-Phone-Ask` |
| `food-almanac/section-right` | `Notes-Web-Right` | `Notes-Phone-Right` |
| `food-almanac/section-badge-question` | `One-Web-Act` | `One-Phone-Act` |
| `food-almanac/section-badge-moves` | `One-Web-Act-All` | `One-Phone-Act-All` |
| `food-almanac/section-finished` | `Book-Web-Notes` | `Book-Phone-Notes` |
| `food-almanac/section-rub-off` | `Notes-Web-Rub` | `Notes-Phone-Rub` |
| `food-almanac/section-no-food` | `Notes-Web-Risk` | `Notes-Phone-Risk` |
| `food-almanac/foods` | `Notes-Web-Foods` | `Notes-Phone-Foods` |
| `food-almanac/signed-out-cover` | `One-Web-Out-Cover` | `One-Phone-Out-Cover` |
| `food-almanac/signed-out-chapter` | `One-Web-Out-Chapter` | `One-Phone-Out-Chapter` |
| `food-almanac/signed-out-section` | `Book-Web-Noteout` | `Book-Phone-Noteout` |
| `food-almanac/signed-out-right` | `One-Web-Out-Read` | `One-Phone-Out-Read` |
| `food-almanac/all-badge-animations` | `Act-All` |  |
| `chapter-challenge/question` | `Book-Web-Test` | `Book-Phone-Test` |
| `chapter-challenge/stamp` | `Book-Web-Teststamp` | `Book-Phone-Teststamp` |
| `week/week` | `Week-Web` | `Week-Phone` |
| `week/one-food` | `Week-Web-Eggs` | `Week-Phone-Eggs` |
| `week/evenings` | `Week-Web-Evening` | `Week-Phone-Evening` |
| `week/two-days` | `Week-Web-Few` | `Week-Phone-Few` |
| `week/signed-out` | `Week-Web-Sample` | `Week-Phone-Sample` |
| `week/headline` | `Week-Web-Headline` | `Week-Phone-Headline` |
| `week/paused` | `Help-Web-Week` | `Help-Phone-Week` |
| `settings/settings` | `Book-Web-Settings` | `Book-Phone-Settings` |
| `settings/paused` | `Help-Web-Settings` | `Help-Phone-Settings` |
| `settings/telegram` | `Book-Web-Telegram` | `Book-Phone-Telegram` |
| `settings/telegram-connected` | `Book-Web-Linked` | `Book-Phone-Linked` |
| `later/section-your-meals` | `Book-Web-Notetell` | `Book-Phone-Notetell` |
| `later/section-drag-meal` | `Notes-Web-Drag` | `Notes-Phone-Drag` |
| `later/retell` | `Book-Web-Swap` | `Book-Phone-Swap` |

These boards have no picture of their own.

| Board | What it is |
| --- | --- |
| `Book-Web` | The site itself on the web. Every page is drawn here |
| `Book-Phone` | The site itself on a phone |
| `Day-Web` | The two halves of Today and Sign in, web |
| `Day-Phone` | The same, phone |
| `Move-Web` | Turning from page to page, with the light. Opens as `today/right` |
| `Move-Phone` | The same, phone |
| `Feast-Web` | Sit down, from name tag to first entry. Opens as `invite/name-tag` |
| `Feast-Phone` | The same, phone |
| `Site-Web-Seat` | The whole way from name tag to first page. Opens as `invite/name-tag` |
| `Site-Phone-Seat` | The same, phone |
| `Book-Web-Badges` | Opens as `food-almanac/cover` |
| `Book-Phone-Badges` | The same, phone |
| `Book-Web-Week` | Opens as `week/week` |
| `Book-Phone-Week` | The same, phone |
| `Act` | One badge animation at a time. The code of all 47 |
| `Stamp` | One chapter stamp, before it is pressed |
| `Stamp-All` | The six chapter stamps, pressed long enough and too lightly |
| `Book-Web-Testdone` | The stamp pressed |
| `Book-Phone-Testdone` | The same, phone |
| `Book-Web-Chapdone` | Back in the chapter, with its stamp |
| `Book-Phone-Chapdone` | The same, phone |

`home/ticks` and `home/emergency` have no board. They appear in `Seat-Web-Ask` and `Seat-Phone-Ask` once you type something and press the button.

## Not here yet

The six chapter stamps, `pictures/stamp-*.svg` in `pictures.json`. They are on the design canvas only. Until they are here, these boards draw a stamp without its picture: `Stamp`, `Stamp-All`, `Book-Web-Testdone`, `Book-Phone-Testdone`, `Book-Web-Chapdone`, `Book-Phone-Chapdone`.
