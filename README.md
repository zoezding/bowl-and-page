# Bowl & Page

A food diary that teaches you nutrition. Write what you ate in one sentence, find a badge, answer one question, and the badge fills with colour.

It is an early build, used by a few friends. It gives general knowledge, not medical advice.

## What is where

| Path | What it holds |
| --- | --- |
| `specs/` | What we are building and why. Start with [overview.md](specs/overview.md) |
| `openapi.yaml` | The one description of the HTTP API |
| `server/` | Swift 6.4.4 server, built with Hummingbird 2 |
| `web/` | React and TypeScript page, built with Vite |
| `policy/` | Rego rules that pick the next knowledge badge |
| `content/` | Lessons, questions, foods and badges, as files |
| `design/` | Settled design work to build from. Not part of the site |
| `compose.yaml` | PostgreSQL for local work |
| `Dockerfile` | One image that holds the server and the built page |

## Run it on your computer

You need Swift 6.4.4 ([swiftly](https://www.swift.org/install/) installs it), Node 22.12 or later, and Docker. Run everything from the top folder.

```sh
cp .env.example .env
docker compose up -d --wait db
swift run --package-path server App
```

`curl -i http://127.0.0.1:8080/health` should answer `200`. The first build takes a few minutes.

In a second terminal, start the page:

```sh
npm --prefix web install
npm --prefix web run dev
```

## Check your work

The badge rules need [OPA](https://www.openpolicyagent.org/docs/#1-download-opa), which `brew install opa` installs. GitHub uses version 1.23.0.

```sh
opa test policy
policy/build.sh
swift test --package-path server
npm --prefix web run build
```

`policy/build.sh` compiles the badge rules for the Swift tests, so run it again whenever a rule changes.

GitHub runs all of these on every pull request, then builds the image and checks `/health` against a real database.

## How we work

Specs come before code. See [specs/README.md](specs/README.md).
