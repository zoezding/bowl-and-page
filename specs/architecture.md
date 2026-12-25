# Architecture

What every feature shares: the parts, and the choices behind them. How one feature works belongs in its `plan.md`.

## The parts

One Swift server and one PostgreSQL database. The server answers the API, sends the built React page, and runs the background jobs. The browser only ever talks to our server. The server talks to Claude, Google and Telegram.

| Part | Where it lives |
| --- | --- |
| The API, described once for both sides | `openapi.yaml` |
| Server | `server/` |
| Page | `web/` |
| Rules that pick the next knowledge badge | `policy/` |
| Lessons, questions, foods, badges and fixed replies | `content/` |
| What people wrote and collected | The database, and nowhere else |

## Choices we made

To change one, edit this table in its own pull request and say why.

| Choice | Why | What it costs |
| --- | --- | --- |
| Swift server, with Hummingbird 2 | Its owner wants to learn and practise Swift | Fewer ready-made parts than other languages |
| React, TypeScript and Vite for the page | Tapping words, stamping and colouring all change the page in place | Two languages. `openapi.yaml` keeps them in step |
| Motion for movement, our own code for pencil strokes | Folds follow your hand, and a badge can fly from the sentence to its page | One more library |
| DigitalOcean in Toronto for the server and the database | A push to `main` deploys it, and backups are included | |
| Claude reads entries, starting with Haiku 5.5, behind a Swift protocol | A small model may be enough, and we can swap it | We measure it on test sentences first |
| Badge rules in Rego, run by swift-opa | Rules can change without touching Swift | One more language, and swift-opa is not at 1.0. If it won't run in our server, the same rules become a Swift function |
| Content in files, not in the database | Every changed word can be reviewed | A new lesson needs a deploy |
| Code fills the blanks in lessons, not AI | The result is always the same | |
| The `Entry` table is its own queue | An entry and its next step are saved together, so a restart loses nothing | We write the retry logic ourselves |
| Export to PDF uses the browser's own print | Only one print-friendly page to make | One more click for the reader |
| No email and no entry limits in v0 | Only friends use it | A monthly spending cap at the AI provider instead |
