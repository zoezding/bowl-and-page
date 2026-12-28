# Screens

Every settled state of every page, on the web and on a phone. The [build order](../../architecture/build-order.md) says which step needs which.

A picture shows the layout. What it can't show is in the [handoff](../handoff.md). [`product/`](../../product/overview.md) decides what happens, and [`palette.css`](../palette.css) decides the colours. The code each picture was drawn with is in [`canvas/`](../canvas/README.md), under the board's name.

The names, meals and dates are made up. A phone picture shows one screen, so the page may go on below it. Window light, lamp light and movement are part of the design, and a still picture shows only one moment of them.


## Home

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `day` | The table, ready for a first entry. Press play and the board walks through the whole site | [picture](home/day-web.webp) | [picture](home/day-phone.webp) |
| `ticks` | The two ticks before the first entry | [picture](home/ticks-web.webp) | [picture](home/ticks-phone.webp) |
| `emergency` | An emergency typed on the home page | [picture](home/emergency-web.webp) | [picture](home/emergency-phone.webp) |
| `no-invite` | No invite: one line where you would type | [picture](home/no-invite-web.webp) | [picture](home/no-invite-phone.webp) |
| `no-invite-food` | No invite, a food picked: one fact on the plate | [picture](home/no-invite-food-web.webp) | [picture](home/no-invite-food-phone.webp) |
| `not-saved` | Not about food, so not saved. The words stay | [picture](home/not-saved-web.webp) | [picture](home/not-saved-phone.webp) |
| `elsewhere` | For v1: outside Canada and the United States | [picture](home/elsewhere-web.webp) |  |

## Invites

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `in-chat` | The link in a chat, with its preview |  | [picture](invite/in-chat-phone.webp) |
| `link-preview` | The preview picture. Every friend gets the same one | [picture](invite/link-preview.webp) |  |
| `name-tag` | Opened: a name tag on the table | [picture](invite/name-tag-web.webp) | [picture](invite/name-tag-phone.webp) |
| `name-tag-night` | Opened at night: a lamp follows the pointer | [picture](invite/name-tag-night-web.webp) | [picture](invite/name-tag-night-phone.webp) |
| `seated` | Sit down: the table lies flat, the food stands up | [picture](invite/seated-web.webp) | [picture](invite/seated-phone.webp) |
| `taken` | The seat is taken | [picture](invite/taken-web.webp) | [picture](invite/taken-phone.webp) |
| `in-chat-app` | Opened inside a chat app: asks for a browser first |  | [picture](invite/in-chat-app-phone.webp) |
| `first-page` | Signed in: the name tag is taped to the first page | [picture](invite/first-page-web.webp) | [picture](invite/first-page-phone.webp) |
| `bot-message` | What Zoe sees: the bot only says who sat down |  | [picture](invite/bot-message-phone.webp) |

## Sign in

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `after-trial` | After a trial | [picture](sign-in/after-trial-web.webp) | [picture](sign-in/after-trial-phone.webp) |
| `no-trial` | Without a trial | [picture](sign-in/no-trial-web.webp) | [picture](sign-in/no-trial-phone.webp) |
| `cancelled` | Cancelled at Google | [picture](sign-in/cancelled-web.webp) | [picture](sign-in/cancelled-phone.webp) |
| `google-down` | Google does not answer | [picture](sign-in/google-down-web.webp) | [picture](sign-in/google-down-phone.webp) |
| `from-almanac` | From the Food Almanac, with the stickers they have | [picture](sign-in/from-almanac-web.webp) | [picture](sign-in/from-almanac-phone.webp) |

## Today

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `trial-first` | The first trial entry | [picture](today/trial-first-web.webp) | [picture](today/trial-first-phone.webp) |
| `trial-full` | Three trial entries: asks to sign in | [picture](today/trial-full-web.webp) | [picture](today/trial-full-phone.webp) |
| `first-sign-in` | Just signed in after a trial | [picture](today/first-sign-in-web.webp) | [picture](today/first-sign-in-phone.webp) |
| `no-trial` | Just signed in without a trial | [picture](today/no-trial-web.webp) | [picture](today/no-trial-phone.webp) |
| `empty` | Nothing written yet today | [picture](today/empty-web.webp) | [picture](today/empty-phone.webp) |
| `question` | Just written: tap one of your own words to answer | [picture](today/question-web.webp) | [picture](today/question-phone.webp) |
| `wrong` | Wrong answer, with the reason | [picture](today/wrong-web.webp) | [picture](today/wrong-phone.webp) |
| `right` | Right answer: butter, colour, the date | [picture](today/right-web.webp) | [picture](today/right-phone.webp) |
| `skipped` | Question skipped: the pencil outline stays | [picture](today/skipped-web.webp) | [picture](today/skipped-phone.webp) |
| `three-choices` | Only one food written, so three choices instead | [picture](today/three-choices-web.webp) | [picture](today/three-choices-phone.webp) |
| `food-badge` | No knowledge badge to bring, so a food badge | [picture](today/food-badge-web.webp) | [picture](today/food-badge-phone.webp) |
| `feeling` | A feeling | [picture](today/feeling-web.webp) | [picture](today/feeling-phone.webp) |
| `claim` | Something they heard | [picture](today/claim-web.webp) | [picture](today/claim-phone.webp) |
| `next-page` | Nothing new to bring, so the next page of the book | [picture](today/next-page-web.webp) | [picture](today/next-page-phone.webp) |
| `past-day` | A past day, opened from the folds below | [picture](today/past-day-web.webp) | [picture](today/past-day-phone.webp) |
| `past-day-edit` | Editing a past day: time, words, or delete | [picture](today/past-day-edit-web.webp) | [picture](today/past-day-edit-phone.webp) |
| `week-question` | The question kept from last week | [picture](today/week-question-web.webp) | [picture](today/week-question-phone.webp) |
| `week-question-after` | It steps aside for a question, then comes back | [picture](today/week-question-after-web.webp) | [picture](today/week-question-after-phone.webp) |
| `vague` | A vague entry: you can add what was in it | [picture](today/vague-web.webp) | [picture](today/vague-phone.webp) |
| `not-eaten` | Maybe not eaten: asks first | [picture](today/not-eaten-web.webp) | [picture](today/not-eaten-phone.webp) |
| `unrelated` | Not about food, so not saved | [picture](today/unrelated-web.webp) | [picture](today/unrelated-phone.webp) |
| `a-question` | A question, not an entry | [picture](today/a-question-web.webp) | [picture](today/a-question-phone.webp) |
| `hard-to-read` | Unreadable, so not saved | [picture](today/hard-to-read-web.webp) | [picture](today/hard-to-read-phone.webp) |
| `slow` | The AI is slow: saved first, sorted later | [picture](today/slow-web.webp) | [picture](today/slow-phone.webp) |
| `emergency` | An emergency | [picture](today/emergency-web.webp) | [picture](today/emergency-phone.webp) |
| `hard-time` | Barely eating: where to get help | [picture](today/hard-time-web.webp) | [picture](today/hard-time-phone.webp) |
| `hard-time-signed-out` | The same, signed out | [picture](today/hard-time-signed-out-web.webp) | [picture](today/hard-time-signed-out-phone.webp) |
| `hard-time-next-day` | The next day: badges and questions stay paused | [picture](today/hard-time-next-day-web.webp) | [picture](today/hard-time-next-day-phone.webp) |
| `dizzy` | Dizzy or shaky | [picture](today/dizzy-web.webp) | [picture](today/dizzy-phone.webp) |
| `night` | Written at night: a desk lamp | [picture](today/night-web.webp) | [picture](today/night-phone.webp) |
| `step-back` | Step back: all four pages on one sheet | [picture](today/step-back-web.webp) |  |

## Food Almanac

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `cover` | The cover, where the badges are stickers. One line names the page that is still waiting | [picture](food-almanac/cover-web.webp) | [picture](food-almanac/cover-phone.webp) |
| `cover-hidden-badge` | A hidden badge, lifted out of the pile | [picture](food-almanac/cover-hidden-badge-web.webp) | [picture](food-almanac/cover-hidden-badge-phone.webp) |
| `cover-full` | All 100 badges, and one lifted out with its slip | [picture](food-almanac/cover-full-web.webp) | [picture](food-almanac/cover-full-phone.webp) |
| `chapter` | A chapter, with its pages unfolded in the contents | [picture](food-almanac/chapter-web.webp) | [picture](food-almanac/chapter-phone.webp) |
| `contents` | On a phone: "Contents" unfolds the whole strip over the page |  | [picture](food-almanac/contents-phone.webp) |
| `chapter-new` | A chapter that is mostly in pencil | [picture](food-almanac/chapter-new-web.webp) | [picture](food-almanac/chapter-new-phone.webp) |
| `chapter-bowl` | Taking one bowl apart, onto three mats | [picture](food-almanac/chapter-bowl-web.webp) | [picture](food-almanac/chapter-bowl-phone.webp) |
| `section-new` | A section none of your meals has to do with | [picture](food-almanac/section-new-web.webp) | [picture](food-almanac/section-new-phone.webp) |
| `section-open` | A section as it opens: the whole lesson, with its badge and the question beside it | [picture](food-almanac/section-open-web.webp) | [picture](food-almanac/section-open-phone.webp) |
| `section-point` | Pointing at one sentence | [picture](food-almanac/section-point-web.webp) | [picture](food-almanac/section-point-phone.webp) |
| `section-put-back` | Put them back yourself: only the lesson changes, and the question stays | [picture](food-almanac/section-put-back-web.webp) | [picture](food-almanac/section-put-back-phone.webp) |
| `section-put-back-wrong` | Wrong mat: it reads the sentence back | [picture](food-almanac/section-put-back-wrong-web.webp) | [picture](food-almanac/section-put-back-wrong-phone.webp) |
| `section-wrong` | A wrong answer: crossed out, with a hint. The lesson stays | [picture](food-almanac/section-wrong-web.webp) | [picture](food-almanac/section-wrong-phone.webp) |
| `section-right` | Right: butter on the page, and the badge acts by itself on its card. Its sticker is in the contents | [picture](food-almanac/section-right-web.webp) | [picture](food-almanac/section-right-phone.webp) |
| `section-badge-question` | A section whose badge moves, before the answer | [picture](food-almanac/section-badge-question-web.webp) | [picture](food-almanac/section-badge-question-phone.webp) |
| `section-badge-moves` | The same kind of badge, coloured in and moving | [picture](food-almanac/section-badge-moves-web.webp) | [picture](food-almanac/section-badge-moves-phone.webp) |
| `section-finished` | A finished section: the lesson with your last meal, and the badge with your notes | [picture](food-almanac/section-finished-web.webp) | [picture](food-almanac/section-finished-phone.webp) |
| `section-rub-off` | Colours: rubbing off the green | [picture](food-almanac/section-rub-off-web.webp) | [picture](food-almanac/section-rub-off-phone.webp) |
| `section-no-food` | A section without foods: one more person in 10,000 | [picture](food-almanac/section-no-food-web.webp) | [picture](food-almanac/section-no-food-phone.webp) |
| `last-page` | The last page of the book: a bowl, and the first sentence of the ending | [picture](food-almanac/last-page-web.webp) | [picture](food-almanac/last-page-phone.webp) |
| `last-page-smaller` | After two taps: a smaller bowl, more words, and the afternoon | [picture](food-almanac/last-page-smaller-web.webp) | [picture](food-almanac/last-page-smaller-phone.webp) |
| `last-page-landed` | After the last tap: the bowl is the full stop | [picture](food-almanac/last-page-landed-web.webp) | [picture](food-almanac/last-page-landed-phone.webp) |
| `foods` | Foods, A to Z | [picture](food-almanac/foods-web.webp) | [picture](food-almanac/foods-phone.webp) |
| `signed-out-cover` | Signed out: one line under the cover says that stickers stay for seven days | [picture](food-almanac/signed-out-cover-web.webp) | [picture](food-almanac/signed-out-cover-phone.webp) |
| `signed-out-chapter` | Signed out: a chapter, all of it open | [picture](food-almanac/signed-out-chapter-web.webp) | [picture](food-almanac/signed-out-chapter-phone.webp) |
| `signed-out-section` | Signed out: a section, the same as signed in | [picture](food-almanac/signed-out-section-web.webp) | [picture](food-almanac/signed-out-section-phone.webp) |
| `signed-out-right` | Signed out: you can still answer | [picture](food-almanac/signed-out-right-web.webp) | [picture](food-almanac/signed-out-right-phone.webp) |
| `all-badge-animations` | The 47 badge animations side by side | [picture](food-almanac/all-badge-animations.webp) |  |

## Chapter challenge

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `question` | A question | [picture](chapter-challenge/question-web.webp) | [picture](chapter-challenge/question-phone.webp) |
| `stamp` | Four right: press the stamp yourself | [picture](chapter-challenge/stamp-web.webp) | [picture](chapter-challenge/stamp-phone.webp) |
| `stamped` | The stamp pressed | [picture](chapter-challenge/stamped-web.webp) | [picture](chapter-challenge/stamped-phone.webp) |
| `chapter-stamped` | Back in the chapter, with its stamp | [picture](chapter-challenge/chapter-stamped-web.webp) | [picture](chapter-challenge/chapter-stamped-phone.webp) |

The last two are pictures of the site, because the stamp drawings came into the repo with it.

## Week

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `week` | A full week | [picture](week/week-web.webp) | [picture](week/week-phone.webp) |
| `one-food` | Eggs tapped: the four days with eggs stand up | [picture](week/one-food-web.webp) | [picture](week/one-food-phone.webp) |
| `evenings` | The sun moved to the evening | [picture](week/evenings-web.webp) | [picture](week/evenings-phone.webp) |
| `two-days` | Only two days written, so no pattern | [picture](week/two-days-web.webp) | [picture](week/two-days-phone.webp) |
| `signed-out` | Signed out: a made-up example | [picture](week/signed-out-web.webp) | [picture](week/signed-out-phone.webp) |
| `headline` | With the last chapter: one clipping to practise on | [picture](week/headline-web.webp) | [picture](week/headline-phone.webp) |
| `paused` | While badges and questions are paused | [picture](week/paused-web.webp) | [picture](week/paused-phone.webp) |

## Settings

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `settings` | Settings | [picture](settings/settings-web.webp) | [picture](settings/settings-phone.webp) |
| `paused` | Badges and questions paused: the first row turns them back on | [picture](settings/paused-web.webp) | [picture](settings/paused-phone.webp) |
| `telegram` | Connecting Telegram | [picture](settings/telegram-web.webp) | [picture](settings/telegram-phone.webp) |
| `telegram-connected` | Connected: mealtimes and questions | [picture](settings/telegram-connected-web.webp) | [picture](settings/telegram-connected-phone.webp) |

## Later

Not in the first version. See [Told with your own meals](../../product/food-almanac.md#later-told-with-your-own-meals).

| State | What it shows | Web | Phone |
| --- | --- | --- | --- |
| `section-your-meals` | An underlined word, with the meals behind it | [picture](later/section-your-meals-web.webp) | [picture](later/section-your-meals-phone.webp) |
| `section-drag-meal` | Dragging another meal into the text | [picture](later/section-drag-meal-web.webp) | [picture](later/section-drag-meal-phone.webp) |
| `retell` | Asks whether to put this meal into the section | [picture](later/retell-web.webp) | [picture](later/retell-phone.webp) |

## Naming

`folder/state-web.webp` and `folder/state-phone.webp`, such as `today/wrong-phone.webp`. A picture that is the same everywhere has no ending, such as `invite/link-preview.webp`.

- Name the state, never a version or a date. A new picture replaces the old one.
- Use made-up meals only.
- When you add or replace a picture, update the table above in the same pull request.
