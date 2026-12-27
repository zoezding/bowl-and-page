# Testing

| What | How | When |
| --- | --- | --- |
| Badge engine | No AI and no database. One row, one test, such as the table of [21 bowls of beef noodle soup](../product/badge-rules.md#what-if-someone-always-eats-beef-noodle-soup). `opa test` checks the rules, and Swift runs the same table again | Every push |
| Content files | [These checks](content-files.md#checks) | Every push |
| Reading entries | With the real AI: 75 sentences from the six chapters, and the 180 of the [reading test](../server/TestData/README.md) | When the prompt or the model changes |
| Trial and signing in | Swift tests against a real PostgreSQL. A stand-in for Google signs its own answers, so our checks really run | Every push |
| Nobody sees anyone else's things | One test signs in as B and tries every address on everything A has. A new address without a line there fails it | Every push |
| Nothing private in logs and alerts | A test writes an odd sentence, makes errors happen, and looks for the sentence and the invite code in them | Every push |
| Emergencies, and not wanting to live | The examples in `emergency.json` and `crisis.json`, read by the Swift tests and by the tests of the page, `npm --prefix web test` | Every push |
| [Safety messages](../product/safety-messages.md) | Each is word for word the one in `product/`, and each phone number in it can be tapped | Every push |
| [When something goes wrong](../product/home-and-sign-in.md#when-something-goes-wrong) | Every row by hand, on a real phone and a computer | Before the first invite |
| The whole way | By hand in a real browser: from an invite link to a right answer, on a phone and on a computer. Playwright can take over once friends use the site. Until then it would only make every check slower | When Today changes |

- Tests that need PostgreSQL use the one in `compose.yaml` on our own computer, and GitHub starts the same version. Without a database they fail. They are never skipped.
- GitHub Actions runs `swift test`, `opa test`, and tests, checks and builds the page. `main` is protected: every change needs a pull request, and `server`, `web` and `image` have to pass before a merge. This holds for Zoe too.
- The rules for `main` are on GitHub, under Settings, Rules, Rulesets. They know the three checks by name. If a job in `ci.yml` gets a new name, change it there too, or nothing can be merged.
- The 75 sentences are under "Sentences to test with" in each chapter of [`content/food-almanac/`](../content/food-almanac/README.md).
- The 180 hold at least two sentences for each of the nine [unexpected cases](../product/entries.md#when-an-entry-is-something-unexpected) that Claude recognises. The other five are for code, so their tests need no AI.
- Test sentences are made up. The repo is public, so no real diary entry goes in.

## Privacy and safety, line by line

Every line of [Privacy and safety](../product/privacy-and-safety.md) that isn't marked v1, checked on December 27, 2026. A test named here fails once its line stops being true. "By hand" was in Chrome, as wide as a phone and as a computer, on the real server with a stand-in for Claude.

| The line is about | How it was checked |
| --- | --- |
| Who can see it, on the sign-in page | By hand. DigitalOcean and Cloudflare weren't named there, and now they are |
| No selling, ads or training | The site has no code for either, and [Anthropic doesn't train on it by default](ai.md) |
| One tap to export, one to delete | `theFileHasEveryColumnOfEveryTable` and `afterDeletingNoTableKnowsThem` |
| The page about health data | By hand. Home, Today and Sign in link to it. Every sentence on both privacy pages was compared with the code. Cloudflare's own cookie was missing, and that people can fix an entry |
| A tick of its own for the AI | `nothingIsSavedBeforeTheTwoTicks` |
| Backups and the AI provider | Nothing to test from here. [What we know](deployment.md#backups-and-deleting) |
| No third-party tracking code | The browser loads nothing from another address, because `PageHeaders.swift` forbids it. By hand, 17 pages only asked our own server |
| General knowledge, not medical advice | By hand, on the same 17 pages, signed out, signed in and in a hard time |
| Pregnancy, allergies, illnesses and medicine | `aHealthNoteAsksThemToTalkToADoctor`, which was missing, `onlyTheBookAsksAfterAHealthNote`, `aHealthNoteKeepsMealsOutOfItsSections`, `aHealthNoteKeepsTheOtherSections` and `whatTheyForgetIsGoneFromEveryEntry` |
| Not wanting to live | `theMessagesThatCannotWait`, `aMessageThatCodeFoundNeedsNoClaude` and `onlySomethingCalmBringsABadge`, and the examples in `crisis.json`. By hand, before the two ticks: nothing is sent |
| Barely eating | `theMessageGoesTheNextDayAndTheBadgesStayStopped`, `whileBadgesAreStoppedNoneShows`, `inAHardTimeTheBookKnows` and `turnedBackOnTheNextEntryBringsABadge`. By hand, the same day and the next, signed out and signed in |
| Dizzy or shaky | `eachCaseShowsItsMessage` and `theMessagesAreWordForWordThoseOfTheProduct` |

The bot, the weekly summary and the emails have to keep these lines too, once they are there.
