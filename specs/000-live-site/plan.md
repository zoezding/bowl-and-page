# 000 Live site: plan

Spec: [spec.md](spec.md)

## Approach

The setup is the one we chose for the whole site: one image with the Swift server and the built page, on DigitalOcean App Platform in Toronto. The server sends the page. It runs without a database, because there is nothing to save yet.

What we turned down:

- **A static page on Cloudflare.** Free, but it is a second way to go live that we would throw away with the first real feature.
- **The database from the first day.** It costs more than the server, and would stay empty. Task 0.8 in `001-foundation` adds it, together with the first table.

This does part of tasks 0.5 and 0.7 in `001-foundation`. Left for 0.5 are the routes, the other pages, and answering unknown addresses with `index.html`. Left for 0.7 are the database with TLS and at most 8 connections.

## Parts

| Part | Where |
| --- | --- |
| The page | `web/src/home/`. `Home.tsx` draws it once, `table.ts` moves the foods, `light.ts` draws the light |
| Where each food stands | `places.ts`, with the numbers of `Seat-Web` and `Seat-Phone` in `design/canvas/` |
| Sending the page | `FileMiddleware`, which comes with Hummingbird |
| What the browser may do, and how long it keeps a file | `PageHeaders.swift` |
| The settings of the live site | `.do/app.yaml` |

One new library: `@fontsource-variable/literata`, our own copy of the font, so Google doesn't learn who visits.

The table is our own code, with no animation library. `table.ts` works out where everything falls on the screen, and asks for no more pictures once nothing moves.

## API

Nothing new. `/health` answers `200` when there is no database to ask.

## Data

None.

## Putting it online

Once, in this order. Zoe has to do what needs her password, her card or her yes.

1. **DigitalOcean.** Make an account and add a way to pay. The server costs [US$5 a month](https://docs.digitalocean.com/products/app-platform/details/pricing/).
2. **The app.** Create an app from the GitHub repo `zoezding/bowl-and-page`, branch `main`. Give DigitalOcean access to this one repo only.
3. **Its settings.** Under Settings, App Spec, upload `.do/app.yaml`. Do the same whenever that file changes, because App Platform keeps its own copy.
4. **Look at it** at the address that ends in `ondigitalocean.app`.
5. **The domain, at Cloudflare.** Two `CNAME` records, `@` and `www`, both to that address. Set them to "DNS only". DNSSEC has to be off, because [App Platform doesn't support it](https://docs.digitalocean.com/products/app-platform/how-to/manage-domains/). App Platform gets the certificate by itself.

To go back to an earlier version, choose it under Activity in App Platform, or revert the pull request.

## Risks

| Risk | How we find out early | If it happens |
| --- | --- | --- |
| Building Swift takes App Platform too long or too much memory | The first deploy | Build the image on GitHub, which already does so for every pull request, and let App Platform fetch it |
| Moving the table is slow on an older phone | Zoe tries it on a real phone | Start seated, with the light standing still |
| Someone forgets `DATABASE_HOST` later, and `/health` says all is well | The server writes a line in its log when it starts without one | Task 0.8 makes it required again |

## Tests

| Rule | Checked by |
| --- | --- |
| R1, R3, R4, R5 | By hand in Chrome, at eight sizes from 360 to 1920 wide, by day and by night, with reduced motion, by dragging, tapping and from the keyboard |
| R2 | [facts.md](facts.md) |
| R6 | The content security policy blocks any other address. `PageTests`, and the image check in CI |
| R7 | The first merge after the site is up |
| The server sends the page, and starts without a database | `PageTests`, and the image check in CI |

Not tried yet: Safari, Firefox and a real phone.

## Constitution check

- **1, reward noticing.** No fact says whether a food is good for you.
- **8, leaving is easy.** Nothing is kept, and there are no trackers. DigitalOcean sees IP addresses, as any host does. Our own log has the address of the page and no visitor.
- **10, stay small.** One server, and one library with its reason above.
