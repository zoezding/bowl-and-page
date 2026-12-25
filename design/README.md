# Design

Settled design work that the code will be built from. Nothing here is part of the site: it isn't built, tested or shipped.

The pages are still being designed, so they are not here yet. A design comes into this folder once it is settled.

## What is here

| File | What it shows | Used for |
| --- | --- | --- |
| `motion/PencilBadge.jsx` | A pencil outline being coloured in, stroke by stroke | A right answer |
| `motion/cart.js` | A cart of iron that rolls once you fit two orange slices | After the badge *Vitamin C helps iron* is coloured in |
| `motion/glass.js` | Two hourglasses that run at different speeds | After the badge *What keeps you full* is coloured in |
| `motion/util.js` | Canvas and pencil helpers for the two above | |

The badge drawings are in [`content/badges/`](../content/badges/README.md), because the site uses them as they are.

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
