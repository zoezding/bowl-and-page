# Bowl & Page

Every bowl has a page. Bowl & Page is a food diary that explains what’s on your plate. Write what you ate in one sentence, get a badge, answer one question, and the badge fills with colour.

Work on it stopped on 29 December 2026. [bowlandpage.com](https://bowlandpage.com) keeps the book, the table of food and the example week, and runs [without a server](architecture/deployment.md#without-a-server). The diary isn't online any more. It works on your own computer, and all of its code is here. It gives general knowledge, not medical advice.

See what it will look like in [a walkthrough with pictures](design/walkthrough.md).

## What is where

| Path | What it holds |
| --- | --- |
| `product/` | What Bowl & Page does, with every rule. Start with [overview.md](product/overview.md) |
| `architecture/` | How it is built. Start with [architecture.md](architecture/architecture.md). What comes next is in [build-order.md](architecture/build-order.md) |
| `openapi.yaml` | The one description of the HTTP API |
| `server/` | Swift 6.4.4 server, built with Hummingbird 2 |
| `web/` | React and TypeScript page, built with Vite |
| `policy/` | Rego rules that pick the next knowledge badge |
| `content/` | Lessons, questions, foods and badges, as files |
| `design/` | Settled design work to build from. Not part of the site |
| `compose.yaml` | PostgreSQL for local work |
| `Dockerfile` | One image that holds the server, the compiled badge rules and the built page |
| `web/Dockerfile` | The live site: only files |
| `.do/app.yaml` | The settings of the live site. [How it goes online](architecture/deployment.md#without-a-server) |
| `.do/app-with-the-diary.yaml` | The settings with the server and the database |

## Run it on your computer

You need a Mac with macOS 15 or later, or Linux. Do this part once:

| Install | How, on a Mac |
| --- | --- |
| Apple's command line tools | `xcode-select --install`. If you have Xcode, you have them |
| Docker | `brew install --cask docker-desktop`, then open it and wait until it says it is running |
| Node 22.22 or later | `brew install node` |
| [OPA](https://www.openpolicyagent.org/docs/#1-download-opa), which compiles the badge rules | `brew install opa`. GitHub uses version 1.23.0 |
| Swift 6.4.4 | Get [swiftly](https://www.swift.org/install/), run `swiftly init --skip-install`, open a new terminal, and run `swiftly install` in this folder. It reads the version from `.swift-version` |

Then compile the badge rules, and start the database and the server. Run everything from the top folder.

```sh
cp .env.example .env
policy/build.sh
docker compose up -d --wait db
swift run --package-path server App
```

The first build takes five to eight minutes, because it also builds the tool that makes Swift from `openapi.yaml`. Then `curl -i http://127.0.0.1:8080/health` in another terminal should answer `200`. A `503` means the server runs but can't reach the database.

To see the page, start it in a second terminal and open http://localhost:5173:

```sh
npm --prefix web install
npm --prefix web run dev
```

http://localhost:8080 shows the page as the live site would. Build it first, and again after each change: `npm --prefix web run build`.

The Food Almanac is at http://localhost:5173/almanac. It needs the server too, because the server checks the answers.

To see the live site, which has no server, build it and open http://localhost:4173. Build the usual page again before you go back to the diary.

```sh
npm --prefix web run build:book && npm --prefix web run pictures
npm --prefix web exec vite preview
```

To make an invite, run this while the database is running. It answers with a link to your own computer, so build the page first:

```sh
swift run --package-path server App invite "Ming" --line "You always get the noodles." --foods noodles,eggs
```

To change the page while you look at it, open the same link at `http://localhost:5173`.

To see the site as it will be once it's open to everyone, set `OPEN_TO_EVERYONE=true` in `.env`. Then nobody needs an invite.

To see an entry bring its badge, put your own `ANTHROPIC_API_KEY` into `.env`, and write “Beef noodle soup”. Without a key, entries are saved and wait.

## Check your work

```sh
docker compose up -d --wait db
opa test policy foods:content/foods.json
policy/build.sh
swift test --package-path server
npm --prefix web test
npm --prefix web run build
```

Some Swift tests talk to the database, and fail without it. The server and the Swift tests read the badge rules that `policy/build.sh` compiled, so run it again whenever a rule or `content/foods.json` changes.

GitHub runs all of these on every pull request, then builds the image and checks `/health` against a real database.

## How we work

Pick the next task from the [build order](architecture/build-order.md). The description of its pull request is the spec. Everything you need for it is in this repo: `product/` says what people can do, `architecture/` how to build it, and `design/` how it looks. If something changes, change those pages in the same pull request.
