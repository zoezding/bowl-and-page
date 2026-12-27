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
