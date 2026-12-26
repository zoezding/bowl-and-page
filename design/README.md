# Design

Settled design work that the code will be built from. Nothing here is part of the site: it isn't built, tested or shipped.

Ideas, drafts and versions we didn't pick stay on the design canvas. A design comes into this folder once it is settled, and replaces the one before it. Git keeps the old one.

## What is here

| File | What it shows | Used for |
| --- | --- | --- |
| [`screens/`](screens/README.md) | A picture of every settled state, on the web and on a phone | The feature that builds the page |
| [`walkthrough.md`](walkthrough.md) | The whole site in 18 of those pictures, with the badges | Showing someone what Bowl & Page is |
| [`handoff.md`](handoff.md) | What the pictures can't show: what happens when you touch something, how many, how fast, and the edge cases | The feature that builds the page |
| [`canvas/`](canvas/README.md) | The code those pictures were drawn with, one file per board | Looking up sizes, timings and movement |
| `palette.css` | Every colour, as CSS variables | The whole site |
| `palette.svg` | The same colours as a picture | |
| `cover-paper.webp` | A fine paper grain, 640 × 640, see-through | Laid over `--cover` on the two covers, and on name tags. Tiled at 320 px |
| `motion/PencilBadge.jsx` | A pencil outline being coloured in, stroke by stroke | A right answer |
| `motion/cart.js` | A cart of iron that rolls once you fit two orange slices | After the badge *Vitamin C helps iron* is coloured in |
| `motion/glass.js` | Two hourglasses that run at different speeds | After the badge *What keeps you full* is coloured in |
| `motion/util.js` | Canvas and pencil helpers for the two above | |

The badge drawings are in [`content/badges/`](../content/badges/README.md), because the site uses them as they are.

## Colours

![Swatches of the palette](palette.svg)

The page is neutral, and only two colours speak. **Butter means you learned something:** the page fills with it after a right answer. **Wine means look here:** a question, the date stamp, the current tab, an error. Any other colour belongs to a badge.

`palette.css` is the source. If a colour changes, change it there and redraw the picture.

Text needs a contrast of at least 4.5 to 1. These pairs fall short, so don't use them:

| Don't put | On | Contrast | Use instead |
| --- | --- | --- | --- |
| `--text-muted` | `--butter`, `--fold-5` | 4.1 | `--text-muted-on-butter` |
| `--text-muted` | `--fold-3` | 4.4 | `--text` |
| `--text-muted` | `--fold-4` | 3.3 | `--text` |
| `--text-dim` | Anything but `--paper` | 4.3 or less | `--text-muted` or `--text` |

The site uses one typeface, [Literata](https://fonts.google.com/specimen/Literata).

## Try the two animations

```sh
python3 -m http.server 8000 --directory design/motion
```

Then open http://localhost:8000. Drag things, or press Tab and use Enter and the arrow keys.

## Before you use this code

It was written to try an idea, not to ship. Take the behaviour and the numbers from it, then write it again in TypeScript for the feature's spec. Three things have to survive:

- With reduced motion turned on, the end state shows at once.
- Everything you can drag also works from the keyboard.
- The loop stops when nothing moves.
