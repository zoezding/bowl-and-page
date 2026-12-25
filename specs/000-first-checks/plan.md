# 000 First checks: plan

Spec: [spec.md](spec.md)

## Approach

Both experiments are small library targets inside `server/`, next to the server and not yet used by it. If they work, the features that need them import them as they are. We turned down separate packages: they would each need their own list of library versions, and wouldn't show that the libraries work together.

| Target in `server/` | What it is | Library it adds |
| --- | --- | --- |
| `BadgeRules` | Runs the compiled Rego rules | `swift-opa` |
| `EntryReader` | Asks Claude to read one entry, and the types of its answer | `async-http-client` |
| `reading-test` | The command that runs the 50 entries and writes the report | none |

## Reading an entry

One request to the Messages API for each entry. The answer has a fixed shape, set by a JSON schema in `output_config.format`.

| Field | What it holds |
| --- | --- |
| `safety` | `none`, `emergency`, `restricting`, `dizzy_or_shaky`, `stopping_medicine`, `sick_after_eating` or `unsafe_leftovers` |
| `health_notes` | Any of pregnancy, allergy, diabetes, kidney disease, and medicine for blood sugar, blood pressure or clotting |
| `situation` | `log`, `unrelated`, `unreadable`, `question`, `not_eaten` or `maybe_not_eaten` |
| `about_section` | For a question, the `id` of the closest lesson |
| `meals` | For each meal: the dish, whether its name is plural, the time, and the foods. For each food: its words in the entry and its `id` in `content/foods.json` |
| `feelings` | For each feeling: its words, its kind, the time, and the meal in this entry it belongs to |
| `claims` | For each claim: its words, the food it is about, and whether it tells people to avoid it |

A time is what the words say, not what the clock says: a day (`today`, `yesterday`), a clock time (`8:00`), morning or evening, and a part of the day (`lunch`). Code turns that into a moment later, because only code knows the person's time zone.

Three choices come from how Claude checks a schema today:

- **Every field is required, and "nothing" is a value of its own** such as `none` or an empty list. A schema may hold at most 16 fields that can be null.
- **Fixed answers are lower case and hold no spaces.** Haiku 5.5 can change a capital in them, usually after a space.
- **Meals, feelings and claims are three lists.** One mixed list would need a choice between three shapes for every item.

What Claude sends back is still checked in code: every `words` must appear in the entry letter for letter, and in order.

## Running a rule

`opa build --target plan` compiles `policy/*.rego` into a folder that swift-opa can load. `policy/build.sh` does this, and the tests and the image use the same script. The compiled folder is not committed.

The rule takes the foods, feelings and claims in an entry and the badges already found. It hands back one badge `id`, or nothing. This first version only knows the nine badges a trial can bring.

## Data

`content/foods.json` starts here, with the `id`, name and other names of the 181 foods. Groups, nutrients and the rest arrive with the feature that uses them.

## Risks

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| 181 foods make the schema too complex | The first request fails with `Schema is too complex for compilation.` | Claude answers in words, and code matches them to the food list |
| swift-opa lacks something our rule needs, or changes before 1.0 | The shared test cases run on every pull request | Its version is pinned. After three days, a Swift function takes over |
| Libraries ask for versions that clash | A one-off build with all of them, on Linux and on a Mac | We drop or replace one, and change `specs/architecture.md` |
| The test costs more than expected | The report adds up the tokens | 500 short requests to Haiku 5.5 should stay under one US dollar |

## Tests

| Rule | Checked by |
| --- | --- |
| R1 | Reading the entries in review |
| R2 | A test that the key isn't in the request's body. It only goes in a header, and nothing prints it |
| R3, R4 | Tests of the scoring, with answers written by hand |
| R5 | The report |
| R6, R7 | `policy/testdata/trial.json`, read by `opa test` and `swift test` |
| R9 | The one-off build, with its versions listed in the pull request |

## Constitution check

- **Rule 3, AI sorts and code decides.** Claude only says which food, feeling or claim the words mean. It never picks a badge.
- **Rule 6, every entry is health data.** The report holds entries, but only made-up ones.
- **Rule 10, stay small.** `swift-opa` and `async-http-client` are both in `specs/architecture.md` or come with a choice made there.
