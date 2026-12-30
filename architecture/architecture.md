# Architecture

**The live site is only a part of this** since 29 December 2026: the book, [without a server or a database](deployment.md#without-a-server), for free. What follows is the site with the diary.

How Bowl & Page is built. There is one Swift server and one PostgreSQL database. The same server sends out the React page. Lessons and questions live in this repo with the code and are the same for everyone, and the database only holds what belongs to a person. It costs about US$21 a month.

What people can do, and every rule about it, is in [`product/`](../product/overview.md). These pages only say how we build it. If the two disagree about behaviour, the product pages are right.

They describe the whole of v0, so much of it doesn't exist yet. The step numbers are the ones in the [build order](build-order.md).

## The pages

| Page | What it holds |
| --- | --- |
| This one | The parts, and how they connect |
| [Build order](build-order.md) | The steps, the small tasks in each, and when one is done |
| [Rules](rules.md) | What holds for everything we build |
| [Decisions](decisions.md) | What we chose, why, and what it costs us |
| [The path of an entry](entry-flow.md) | What happens in the server after someone writes a sentence |
| [AI](ai.md) | What Claude hands back, how code checks it, and how we test it |
| [Badge engine](badge-engine.md) | What Rego decides, what Swift decides, and what passes between them |
| [Front end](front-end.md) | How the page is written |
| [Movement](movement.md) | How everything that moves is built |
| [Content files](content-files.md) | The files that hold lessons, questions, foods and replies, and their checks |
| [Data](data.md) | The 17 tables |
| [API](api.md) | Every address, and the step it arrives in |
| [Invites, trial and signing in](sign-in.md) | From an invite link to an account |
| [Background jobs](jobs.md) | What the server does on a timer |
| [Telegram](telegram.md) | How the bot is connected |
| [Limits and costs](limits-and-costs.md) | What we pay, and what stops it from growing |
| [Deployment](deployment.md) | Going live, backups, and hearing about errors |
| [If data gets out](data-breach.md) | What to do, whom we tell, and by when |
| [Testing](testing.md) | What we test, how and when |
| [Versions](versions.md) | The libraries, and the ones we hold back on purpose |

## How it connects

```mermaid
flowchart LR
    browser["<b>Browser</b><br/>The React page,<br/>on a phone and on a computer"]
    telegram["<b>Telegram</b><br/>People write here too,<br/>and the bot asks questions.<br/>From step 4"]

    subgraph toronto["DigitalOcean, Toronto"]
        subgraph server["Swift server, Hummingbird 2"]
            files["<b>Page files</b><br/>The built page, the font<br/>and the badge drawings"]
            api["<b>API</b><br/>Entries, answers, settings,<br/>and who is signed in"]
            engine["<b>Badge engine</b><br/>Picks the badge an entry brings"]
            content["<b>Lessons and questions</b><br/>Files from this repo"]
            jobs["<b>Background jobs</b><br/>Try the AI again, bot questions,<br/>weekly summaries"]
        end
        db[("<b>PostgreSQL</b><br/>Only what belongs to a person,<br/>and the jobs that wait")]
    end

    google["<b>Google</b><br/>Only for signing in"]
    ai["<b>Claude</b><br/>Gets what someone wrote,<br/>not who wrote it"]
    resend["<b>Resend</b><br/>The email on Mondays,<br/>from v1"]

    browser <--> server
    telegram <--> server
    server <--> db
    server <--> google
    server <--> ai
    server -.-> resend
```

- The browser only talks to our server. It never reaches the AI or the database itself.
- Background jobs run in the same program as the page. PostgreSQL holds the queue, so v0 needs no Redis and no second machine.

## Where each part lives

| Part | Where |
| --- | --- |
| The API, described once for both sides | `openapi.yaml` |
| Server | `server/` |
| Page | `web/` |
| Rules that pick the next knowledge badge | `policy/` |
| Lessons, questions, foods, badges and fixed replies | `content/` |
| Settled pictures and the code they were drawn with | `design/`, which is not part of the site |
| What people wrote and collected | The database, and nowhere else |

## Keeping these pages true

- They always say how it works now, or how it will. The description of a pull request is the spec of that piece of work, and stays there as history.
- When a pull request changes how something works, change the page in the same pull request. If something was missing here, add it.
- When code exists, it wins over a detail on these pages: `openapi.yaml` for the shape of a request, the migrations for a column, the lock files for a version. Fix the page when you notice.
