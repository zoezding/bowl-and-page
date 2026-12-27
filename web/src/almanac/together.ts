import type { Schemas } from "../api/server";

/** The day each badge was coloured in, by its id, and in the order they were. */
export type Stickers = Record<string, string>;

/** Whether every page of the book is coloured in. */
export const isFinished = (chapters: Pick<Schemas["Chapter"], "sections">[], stickers: Stickers) =>
  chapters.every(({ sections }) => sections.every(({ id }) => id in stickers));

/** Those in this browser and those the server has. When both have one, the earlier day is on its stamp. */
export function together(here: Stickers, kept: Schemas["ColouredBadge"][]) {
  const all = { ...here };
  for (const { id, date } of kept) {
    const other = all[id];
    if (!other || date < other) all[id] = date;
  }
  return all;
}
