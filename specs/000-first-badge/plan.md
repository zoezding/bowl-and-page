# 000 First badge: plan

Spec: [spec.md](spec.md)

## Approach

Two small addresses on the Swift server and one React page. The browser remembers what was found and sends it along, so there is no database.

What we turned down:

- **Everything in the browser.** Less to start, but then the answers sit in the page, and no Swift gets written.
- **Waiting for the Rego rule.** It works, in the pull request of task 0.2 in [`000-first-checks`](../000-first-checks/tasks.md), but it needs one more tool on the owner's computer. `TrialBadge.swift` holds the food part of the same order for now, and is tested with the same `policy/testdata/trial.json`. Once the Rego rule is on `main`, it takes over and this file goes.

## API

| Address | What it does |
| --- | --- |
| `POST /api/entries` | Takes the words and the badges already found. Gives back the foods, and the badge with its question, or the emergency reply |
| `POST /api/answers` | Takes a badge and a choice. Gives back whether it is right, and then the hint or the lesson |

`001-foundation` replaces the first with one that saves entries.

## Parts

| Part | Where |
| --- | --- |
| Finding foods in a sentence | `FoodFinder.swift` |
| Picking the badge | `TrialBadge.swift` |
| Reading `content/` when the server starts | `FirstBadgeContent.swift` |
| The two addresses | `FirstBadgeRoutes.swift` |
| The page | `web/src/today/` |

`content/foods.json` is the file of task 0.1, unchanged. `content/emergency.json` is a first draft of the file that task 0.10 in `001-foundation` needs. Its owner still has to read the list.

One new library: `@fontsource-variable/literata`, our own copy of the font, so Google doesn't learn who visits.

## Data

None.

## Risks

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| Finding foods by name reads “no milk” as milk | We know it does | Fine for this page. Claude reads entries in `002-log-a-meal` |
| Colouring is slow on an older phone | The owner tries it on a real phone | Fewer strokes, or a shorter drawing |

## Tests

| Rule | Checked by |
| --- | --- |
| R1 | `FirstBadgeTests`, with the shared cases of the Rego rule |
| R2, R3, R6 | `FirstBadgeTests` |
| R1, against the real image | CI writes “Beef noodle soup” to the image before there is a database |
| R4, R5, R7, R8 | By hand in a browser, at web and phone size |
| R9, R10 | Measured in a browser at 14 window sizes |

## Constitution check

- **3, AI sorts and code decides.** There is no AI here.
- **4, safety comes first.** Emergencies are looked for first. Signs of disordered eating are not, which is why nobody but the owner uses this page.
- **6, every entry is health data.** Entries are never logged or stored. Errors don't repeat what someone wrote.
- **10, stay small.** One library, with its reason above.
