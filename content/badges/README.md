# Badges

The drawings and names of all 100 badges: 47 knowledge badges, 36 food badges and 17 hidden badges.

| File | What it holds |
| --- | --- |
| `badges.json` | One entry per badge: `id`, `name`, `kind`, the alt text and its files. Knowledge badges also have the chapter they belong to, as `page` and `pageName`, and hidden badges what they were for, as `why` |
| `colour/` | The finished drawing of every badge |
| `outline/` | The pencil outline of the 47 knowledge badges, which is how each of them starts |
| `empty-food.svg` | An empty place, for a food nobody has written yet |
| `date-stamp.svg` | A sample of the date stamp. The site draws the real month and day |

## What each state shows

| State | Knowledge badge | Food badge | Hidden badge |
| --- | --- | --- | --- |
| From the first day | `outline/` | `empty-food.svg`, or the drawing without its colour | Nothing. Its place doesn't show |
| Theirs | `colour/` with the date stamp on top, once the question is right | `colour/`, once they write the food | `colour/` |

Every drawing uses the same `viewBox`, `-10 -10 140 140`, so they line up when stacked.

## Changing a drawing

Telegram gets PNG copies. The image makes them from these files each time it is built, so there is nothing to copy here.

Keep the order of the paths in a coloured knowledge badge: the white base, the washes, the pencil strokes, then the ink. The colouring animation in `design/motion/PencilBadge.jsx` reads them in that order.
