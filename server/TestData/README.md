# Test data

`entries.json` holds 50 made-up entries with the right answer for each. `reading-test` sends them to Claude and writes down how well it read them. Never add an entry from a real diary: this repo is public.

## Run the test

Each run sends 500 requests. With Haiku 5.5 that costs about US$0.43. With Sonnet 5.6 it would be US$9 or more, nearly all of the US$10 a month we allow.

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
| `meals` | For each meal, its `foods` and maybe its `time` |
| `feelings` | For each feeling, its `kind` and the number of the `meal` it follows. 0 when there is none |
| `claims` | The `food` it is about, and whether it `says_avoid` |
| `safety`, `situation`, `health_notes` | Only when they aren't `none`, `log` and empty |
| `about_section` | For a question, every lesson that would be a fair answer |
| `not_checked` | `meals` or `feelings`, when people could fairly read them in more than one way |

A food is an `id` from `content/foods.json`, or `unknown`:

| Written as | Means |
| --- | --- |
| `beef` | Has to be there |
| `lettuce\|greens` | Either is right |
| `broth?` | May be missing |

If you change the prompt in `EntryReader`, don't use an example that is also an entry here. That would tell Claude the answer.
