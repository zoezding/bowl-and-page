# Spec-driven development

We decide what to build in writing, then build it. The spec is what we review. The code follows it.

## The steps

Each feature gets a numbered folder, such as `specs/001-foundation/`, with three files.

| Step | File | It answers | Ready when |
| --- | --- | --- | --- |
| 1. Specify | `spec.md` | What will people be able to do, and why? No technology | Nothing is left under "Open questions" |
| 2. Plan | `plan.md` | How will we build it? API, data, risks, tests | It breaks no rule in the constitution |
| 3. Break down | `tasks.md` | What are the small steps, in order? | Every task says how we know it is done |
| 4. Build | code | | Tests pass and the task is ticked |

Steps 1 to 3 go in one pull request, so the whole idea can be reviewed before any code exists. Then each task gets its own pull request.

To start a feature, copy `specs/_template/` to the next number and fill in `spec.md` first.

## When things change

- The spec was wrong: fix the spec in the same pull request as the code.
- A finished feature needs to behave differently: write a new spec that names the old one. The old one stays as history.
- A rule in the way: change [constitution.md](constitution.md) in its own pull request, with the reason.

## Names

- Branches: `001-foundation/spec` for the spec, `001-foundation/0.3-repo` for a task.
- Commits: English, starting with a verb, such as `Add invite links`. Say why in the body when it isn't obvious.
