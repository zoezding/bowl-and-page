# Screens

One picture for each settled state of each page, taken from the design canvas. Specs link to these.

A picture shows the layout. The spec decides what happens, and [`palette.css`](../palette.css) decides the colours.

## The pages

| Folder | States | Status |
| --- | --- | --- |
| `home/` | `day`, `ticks`, `emergency`, `no-invite`, `no-invite-food`, `not-saved` | Settled |
| `invite/` | `link-preview`, `name-tag`, `seated`, `taken`, `in-chat-app` | Settled |
| `sign-in/` | `after-trial`, `no-trial`, `cancelled`, `google-down` | Settled |
| `today/` | `trial-first`, `trial-full`, `first-sign-in`, `no-trial`, `empty`, `emergency` | Settled |
| `today/` | A question, right, wrong, three choices, food badge, feeling, claim, review, stamped, vague, unrelated, a question we don't answer, the other help messages | Pictures come with the spec that needs them |
| `settings/` | `settings` | Settled |
| `settings/` | Connecting Telegram, connected | Pictures come with `006-telegram` |
| `field-notes/` | Cover, chapter, section, foods, full cover. Signed out: chapter, uncut section, cutting it open | Pictures come with `004-field-notes` |
| `page-challenge/` | A question, passed | Pictures come with `005-reviews` |
| `week/` | A full week, only two days | Pictures come with `007-week` |

The names, meals and dates in the pictures are made up. The light on the paper, a window by day and a lamp at night, doesn't show in a still picture.

## Naming

`folder/state-web.webp` and `folder/state-phone.webp`, such as `today/wrong-phone.webp`.

- Name the state, never a version or a date. A new picture replaces the old one.
- Use made-up meals only.
- When you add or replace a picture, update the table above in the same pull request.
