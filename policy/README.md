# Policy

Rego rules that pick the next knowledge badge for an entry.

Nothing here yet. The first rule is a small experiment to see whether [swift-opa](https://github.com/open-policy-agent/swift-opa) can run it inside our server.

## What goes here

| File | What it holds |
| --- | --- |
| `badges.rego` | The rules |
| `badges_test.rego` | Their tests, run with `opa test` |
| `testdata/` | Entries and the badge each should bring, used by the Rego tests and the Swift tests |

## Who decides what

| Rego | Swift |
| --- | --- |
| Which knowledge badge an entry finds | Reading and saving what someone has found |
| What the three trial entries find | Time zones and the daily limit |
| | Food badges and hidden badges |
| | Emergencies |

Swift hands over the foods, feelings and claims in the entry, the lessons that are live, and the day each badge was found. The rules hand back one badge `id`, or nothing.

swift-opa can't read Rego directly. `opa build --target plan` compiles it first.
