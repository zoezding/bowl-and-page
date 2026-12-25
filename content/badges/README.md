# Badges

The drawings and names of 83 badges: 47 knowledge badges and 36 food badges. 17 more will come later.

| File | What it holds |
| --- | --- |
| `badges.json` | One entry per badge: `id`, `name`, `kind`, the alt text and its files. Knowledge badges also have the chapter they belong to, as `page` and `pageName` |
| `colour/` | The finished drawing of every badge |
| `outline/` | The pencil outline of the 47 knowledge badges |
| `empty-knowledge.svg`, `empty-food.svg` | The empty place of a badge nobody has found yet |
| `date-stamp.svg` | A sample of the review stamp. The site draws the real month and day |

## What each state shows

| State | Knowledge badge | Food badge |
| --- | --- | --- |
| Not found yet | `empty-knowledge.svg` | `empty-food.svg` |
| Found | `outline/` | `colour/` |
| First question right | `colour/` | |
| Right again in a review | `colour/` with the date stamp on top | |

Every drawing uses the same `viewBox`, `-10 -10 140 140`, so they line up when stacked.

## Changing a drawing

Keep the order of the paths in a coloured knowledge badge: the white base, the washes, the pencil strokes, then the ink. The colouring animation in `design/motion/PencilBadge.jsx` reads them in that order.
