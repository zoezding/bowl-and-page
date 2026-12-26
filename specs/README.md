# Spec-driven development

We decide what to build in writing, then build it. The spec is what we review. The code follows it.

This folder is about the work: what we build now, and in what order. What the whole product does is in [`product/`](../product/overview.md), and how the whole thing is built is in [`architecture/`](../architecture/architecture.md). Those two always say how things are meant to be today.

| File | What it holds |
| --- | --- |
| [roadmap.md](roadmap.md) | The features in order, where to read about each, and when a step is done |
| [constitution.md](constitution.md) | Rules that hold for every feature |
| `NNN-name/` | One feature: its spec, its plan and its tasks |

A feature's folder holds all sides of it. What people can do is in `spec.md`, how it looks is linked from there to [`design/screens/`](../design/screens/README.md), and how we build it is in `plan.md`.

A feature's spec takes its part from `product/` and adds the detail, and its plan starts from `architecture/`. If they disagree, ask Zoe which one is right and fix the other in the same pull request.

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
- A finished feature needs to behave differently: write a new spec that names the old one, and change `product/` in the same pull request. The old spec stays as history.
- The whole thing is built differently: change `architecture/` in the same pull request.
- A page looks different: replace its picture in `design/screens/` in the same pull request.
- A rule in the way: change [constitution.md](constitution.md) in its own pull request, with the reason.

## Names

- Branches: `001-foundation/spec` for the spec, `001-foundation/0.4-api` for a task.
- Commits: English, starting with a verb, such as `Add invite links`. Say why in the body when it isn't obvious.
