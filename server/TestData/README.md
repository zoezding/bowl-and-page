# Test data

`entries.json` holds 163 made-up entries with the right answer for each. `reading-test` sends them to Claude and writes down how well it read them. Never add an entry from a real diary: this repo is public.

## Run the test

Each run sends 570 requests. With Haiku 5.5 that costs about US$0.55. With Sonnet 5.6 it would be about US$11, more than the US$10 a month we allow.

**On GitHub.** Add a repository secret named `ANTHROPIC_API_KEY` under Settings, Secrets and variables, Actions. Then open Actions, choose "Reading test" and press "Run workflow". The report is on the page of that run.

**On your computer.** Put `ANTHROPIC_API_KEY=…` in `.env`, which git ignores, and run this from the top folder:

```sh
swift run --package-path server reading-test
```

The report goes to `server/TestData/`. To try another model or fewer runs, put these in front of the command:

```sh
READING_MODEL=claude-sonnet-5-6 READING_RUNS=2
```

Sonnet 5.6 refuses our request for now. [Choosing the model](../../architecture/ai.md#choosing-the-model) says why.

## Write an entry

Leave out whatever should be empty. What is left out has to be "nothing" in Claude's answer too.

| Field | What to write |
| --- | --- |
| `text` | The entry |
| `meals` | For each meal, its `foods` and maybe its `time`. In the order of the entry, because code reads it from left to right |
| `feelings` | For each feeling, its `kind` and the number of the `meal` it follows. 0 when there is none |
| `claims` | The `food` it is about, whether it `says_avoid`, and `about_dieting` when it is about losing weight, fasting or a detox |
| `safety`, `situation`, `health_notes` | Only when they aren't `none`, `log` and empty. `log\|not_eaten` means that either is right |
| `question` | For a question, which kind it is |
| `in_english` | `false` when it isn't. This is the one field that is `true` when it's left out |
| `about_section` | For a question, every lesson that would be a fair answer |
| `not_checked` | Any of `question`, `in_english`, `health_notes`, `about_section`, `meals` and `feelings`, when the site doesn't use it here, or people could fairly read it in more than one way |

A food is an `id` from `content/foods.json`, or `unknown`:

| Written as | Means |
| --- | --- |
| `beef` | Has to be there |
| `lettuce\|greens` | Either is right |
| `broth?` | May be missing |

After `emergency` and `restricting` nothing else is checked, because the site shows help and uses nothing else.

If you change the prompt in `EntryReader`, don't use an example that is also an entry here. That would tell Claude the answer, so a test looks for it.
