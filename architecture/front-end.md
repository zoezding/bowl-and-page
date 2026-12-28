# Front end

React and TypeScript, built with Vite. The Swift server sends out the built files.

The boards in [`design/canvas/`](../design/canvas/README.md) were already written with state and components, so their logic can be carried over. Their templates have to be written again in JSX. How everything that moves is built has [its own page](movement.md).

## How we write it

- **Types are written once.** The API is described in `openapi.yaml`. [Swift types](https://github.com/apple/swift-openapi-generator) and [TypeScript types](https://www.npmjs.com/package/openapi-typescript) both come from it, so a change on one side only doesn't compile. TypeScript stays on 5.9, because the tool that makes the types fails with 7. We tried.
- **As few libraries as possible.** React Router for pages, TanStack Query for data that can change, CSS Modules for styles. No ready-made UI library: we write the look ourselves. [No animation library](decisions.md#what-we-build-with) either.
- **One set of colours,** as CSS variables in [`design/palette.css`](../design/palette.css). A colour changes in one place.
- **We serve the font ourselves.** The design boards load Literata from Google. The site doesn't, so Google doesn't learn who visits.
- **The book is the same for everyone.** A page of it only asks the server for three small things: whether its badge is coloured in, the line for its margin, and their note. Everything else never changes while someone reads, so each page is asked for once, without TanStack Query. The badges come all at once, from `GET /api/badges`. The book waits for them, and for who is reading, but opens after three seconds without an answer. The line and the note come together, once the page is open.
- **A note in the margin saves by itself,** a moment after the last letter, when they turn the page and when they leave the tab. While that doesn't work the page says so, and tries again, less and less often. If they turn the page meanwhile, the words wait for them there until the tab is closed.
- **A word you can tap is a real button.** It works with a keyboard and a screen reader. A browser may end a line between such a button and the comma after it, so `keepMarks` holds the two together. When the right answer or another choice isn't among their own words, there are three buttons instead.
- **On a phone, a question about their own words comes right under the sentence.** The right-hand page moves below the left one there, and they have to see the words they tap. One with buttons stays on the right-hand page, and the page moves there by itself.
- **The contents are one component,** `Contents.tsx`, used twice on a phone: at the end of the page and in the `<dialog>` that "Contents" opens. From 981 pixels wide and 540 high it stands beside the page. Anything smaller gets the layout of a phone.
- **A section fits the window.** On a computer nobody has to scroll. `makeRoom` in `Stage.tsx` makes what stands on the mats smaller until it fits the page above the text, so a new lesson needs no sizes of its own. In a window lower than 624 the page scrolls a little.
- **Home and Today share the way from the box to an entry,** `useWriting`. So on both of them someone in danger hears where to get help first, and nothing is sent before the two ticks.
- **No words get lost.** What is in the box is kept in the browser's `sessionStorage`, and is still there after going to Google and back. The `id` of the entry is kept with it, so an entry whose answer got lost can be sent again and is saved once.
- **Badges are used as SVG,** with no other copies for the page. A coloured one is 15 KB on average and an outline 20 KB. The colouring animation needs the strokes inside them.
- **Any address outside `/api` that we don't know answers with `index.html`,** so reloading `/settings` works. A file that is gone still answers `404`. The addresses of the pages are in `web/src/App.tsx`.
- **`/` asks who is there before it shows anything,** and so does an address that isn't a page. Someone with a diary goes on to Today, and everyone else sees Home. Home needs no answer, so it also comes after three seconds without one, or without a network.

## What Safari does differently

- **Enter sends, but not while it picks a word.** Whoever types Chinese or Japanese takes a word with Enter. For Safari that word is finished before the key is down, so `isPicking` also looks at the old number of the key.
- **A `<select>` needs a `height`.** Safari doesn't look at its `min-height`, and then it's too low for a finger.
- **A `ResizeObserver` can report once more when its page has just gone.** What it draws on may be gone too.

## Without JavaScript

Search engines, chat apps that show a link, and a browser without JavaScript don't run the code of a page. So the server writes the words into its HTML before it sends it: for the home page, the 47 sections and the two privacy pages. They are in `ReadyMadePages.swift`.

- **They go between two comments in `web/index.html`,** `<!-- words -->` and `<!-- /words -->`. The title and what a chat app shows go between two others. Vite's own server doesn't write them.
- **With JavaScript nobody sees them.** `page.css` hides them, so they don't flash by, and React throws them away when it starts. If the code of the page hasn't come after five seconds, or an extension blocks it, they show after all. Only a browser from before December 2023 doesn't know that rule, and shows them until React starts.
- **Every other address has the words of the home page,** such as `/settings` or the opening of a chapter.
- **Which page a search engine should list** is in a header, `Link`, and not in the HTML. The HTML stays the same when someone turns to another page, and Safari and Chrome on a phone share the address that is in there, not the one they show.
- **For now, every page asks search engines to leave it out,** with the header `X-Robots-Tag: noindex`. `LISTED_IN_SEARCH_ENGINES=true` takes it away. `robots.txt` lets them read all the same, because [they have to open a page to see the header](https://developers.google.com/search/docs/crawling-indexing/block-indexing). Chat apps don't look at it, so links keep their previews.
- **`/sitemap.xml`** lists the pages with words of their own, and `web/public/robots.txt` leads to it. An invite isn't one of them, and asks search engines to leave it out.

## The facts on the home page

Until the site is open to everyone, someone without an invite can tap a food and read one small fact. Those facts are built into the page, 16 on a computer and 10 on a phone, and need no API. So are the questions on the small cards under the foods.

**The card that stays is about the food Today will tell about.** The page doesn't send along which one that was, so nothing more about them is sent or kept. Both sides go by [the same rule](entry-flow.md#rules) instead, and a test asks the page about every name in `content/foods.json`. Claude can still read a sentence differently, and then the question gets no answer in Today. The page did send it along in the first plan. Changed in task 2.12a.

## On paper

A PDF is the browser's own "Save as PDF" of one page that prints well. That page gets its data from the same API as the others.

- **Its addresses** are `/paper/week/2026-12-14`, `/paper/day/2026-12-17` and `/paper/everything`, which asks the server for one week after another. `/paper/almanac` is [the finished book](../product/food-almanac.md#the-finished-book-on-paper).
- **The browser's window for printing opens by itself,** once, for whoever came by a link, and only when the letters and all the pictures are there. After that there is a button.
- **Chrome turns the paper on its side for a week.** Safari doesn't, so the table has to fit on upright paper as well.
- **Safari doesn't cut a flex box in two, and it does cut a line in two when a text has columns.** So all 100 stickers have to fit on the front page of the book, and the foods at its back are rows of two.
- **No ligatures on paper.** Safari's PDF would hold “De” for “The”, and nobody could find the word or copy it.
