# Working in this repo

Read `product/overview.md`, `architecture/architecture.md` and `specs/constitution.md` before you change anything. Before you write code for a feature, read its spec, and the product and architecture pages that `specs/roadmap.md` lists for it.

## Language

Specs, code, comments, commit messages, branch names and pull requests are in English, even when the conversation is not.

## Workflow

- Specs come before code. `specs/README.md` describes the steps. If the task has no spec, write one first and stop for review.
- Do one task from `tasks.md` at a time, on its own branch. Tick it in the same pull request, once its "Done when" holds.
- If the code has to differ from the spec, change the spec in the same pull request and say why. If that changes what people can do or how the whole thing works, change `product/` or `architecture/` too.
- Never invent product behaviour. If a spec leaves something open, add it to "Open questions" and ask.

## Where things go

| What | Where |
| --- | --- |
| What the whole product does, with every rule | `product/` |
| How the whole thing is built, and why | `architecture/` |
| What one feature adds | `specs/NNN-name/spec.md` |
| How the work on one feature is done | `specs/NNN-name/plan.md` |
| The order of the features, and where each one stands | `specs/roadmap.md` |
| Words, lessons and foods the site shows | `content/` |
| Which knowledge badge comes next | `policy/` |
| How a page looks, once settled | `design/screens/`, and `design/handoff.md` for what a picture can't show |

If they disagree, `product/` decides what happens, `architecture/` how it is built, `content/` the words, `design/palette.css` the colours, and the pictures the layout. If a feature's spec and `product/` disagree, ask Zoe which one is right.

## Commands

Run these from the top folder.

| To | Run |
| --- | --- |
| Start the database | `docker compose up -d --wait db` |
| Start the server | `swift run --package-path server App` |
| Test the badge rules | `opa test policy` |
| Compile the badge rules | `policy/build.sh` |
| Test the server | `swift test --package-path server` |
| Start the page | `npm --prefix web run dev` |
| Check and build the page | `npm --prefix web run build` |

## Things that are easy to get wrong

- Do not log what a user wrote, or put it in an error message or an alert.
- Every query on user data names the user it belongs to.
- `swift test` reads the compiled badge rules. Run `policy/build.sh` again after changing one, or it tests the old rule.
- `web/src/api/schema.d.ts` is generated from `openapi.yaml`. Change the YAML, not the types.
- TypeScript stays on 5.9: `openapi-typescript` 7.13 fails with TypeScript 7.
- Pass a calendar day to PostgreSQL as text such as `2026-12-24`, never as a Swift `Date`, which can shift it by a day.
- The repo is public. No secrets, no real diary entries, no private links.
