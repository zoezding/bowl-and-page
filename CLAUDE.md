# Working in this repo

Read `product/overview.md`, `architecture/architecture.md` and `architecture/rules.md` before you change anything. Before you write code, find the task in `architecture/build-order.md` and read the pages it lists for that step.

## Language

Docs, code, comments, commit messages, branch names and pull requests are in English, even when the conversation is not.

## Workflow

- The spec of a piece of work is the description of its pull request: half a page, from the template. Don't add spec, plan or task files to the repo. There is no `specs/` folder.
- For anything bigger than a small fix, open a draft pull request with only the description first, on an empty commit. Write the code after Zoe says yes.
- A rule that holds after the merge goes into `product/`, `architecture/`, `design/` or `content/`, in the same pull request.
- Do one task from `architecture/build-order.md` at a time, on its own branch, such as `0.4-api`. Tick it in the same pull request, once its "Done when" holds. When a step has no tasks yet, write its list there first and stop for review.
- If the code has to differ from a page, change the page in the same pull request and say why.
- Never invent product behaviour. If `product/` leaves something open, ask, or add it to "Still open" in `product/before-v1.md`.
- Commit messages start with a verb, such as `Add invite links`. Say why in the body when it isn't obvious.

## Where things go

| What | Where |
| --- | --- |
| What the whole product does, with every rule | `product/` |
| How the whole thing is built, and why | `architecture/` |
| What we build next, and when it is done | `architecture/build-order.md` |
| Words, lessons and foods the site shows | `content/` |
| Which knowledge badge comes next | `policy/` |
| How a page looks, once settled | `design/screens/`, and `design/handoff.md` for what a picture can't show |

If they disagree, `product/` decides what happens, `architecture/` how it is built, `content/` the words, `design/palette.css` the colours, and the pictures the layout. If two pages disagree and you can't tell which is right, ask Zoe.

## Commands

Run these from the top folder.

| To | Run |
| --- | --- |
| Compile the badge rules | `policy/build.sh` |
| Start the database | `docker compose up -d --wait db` |
| Start the server | `swift run --package-path server App` |
| Test the badge rules | `opa test policy foods:content/foods.json` |
| Test the server | `swift test --package-path server` |
| Start the page | `npm --prefix web run dev` |
| Test the page | `npm --prefix web test` |
| Check and build the page | `npm --prefix web run build` |
| Build the live site, which has no server | `npm --prefix web run build:book` |
| Make the pictures of the badges for Telegram, after building the page | `npm --prefix web run pictures` |

## Things that are easy to get wrong

- Do not log what a user wrote, or put it in an error message or an alert.
- Every query on user data names the user it belongs to.
- `swift test` needs the database running. Start it first, or the database tests fail.
- The server and `swift test` read the compiled badge rules, and the server doesn't start without them. Run `policy/build.sh` again after changing one, or `content/foods.json`, or they use the old rule.
- `web/src/api/schema.d.ts` and the Swift module `API` are generated from `openapi.yaml` at every build. Change the YAML, not the types.
- A new address in `openapi.yaml` stops the server from compiling until `Handlers` answers it.
- TypeScript stays on 5.9: `openapi-typescript` 7.13 fails with TypeScript 7.
- Pass a calendar day to PostgreSQL as text such as `2026-12-24`, never as a Swift `Date`, which can shift it by a day.
- The repo is public. No secrets, no real diary entries, no private links.

---

Somewhere in this repo, a snail is carrying dinner home.
