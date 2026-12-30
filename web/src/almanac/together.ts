import type { Schemas } from "../api/server";

/** The day each badge was coloured in, by its id, and in the order they were. */
export type Stickers = Record<string, string>;

/** Where a browser keeps them. */
export const KEY = "bowl-and-page.stickers";

export const dateOf = (day: string) => new Date(`${day}T00:00`);

/** Those in this browser. */
export function readStickers(): Stickers {
  try {
    const saved: unknown = JSON.parse(localStorage.getItem(KEY) ?? "{}");
    if (typeof saved !== "object" || saved === null) return {};
    return Object.fromEntries(
      Object.entries(saved).filter(([, day]) => typeof day === "string" && !isNaN(+dateOf(day))),
    );
  } catch {
    return {}; // Some browsers refuse to store anything.
  }
}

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

/**
 * The two hidden badges that need no diary, with the day they were earned: one for the first chapter that is all
 * coloured in, and one for all six. The server gives them by the same rule, in `HiddenBadges.swift`.
 */
export function forChapters(chapters: Pick<Schemas["Chapter"], "sections">[], stickers: Stickers) {
  const days = chapters
    .filter((chapter) => isFinished([chapter], stickers))
    .map(({ sections }) => sections.map(({ id }) => stickers[id]!).toSorted().at(-1)!)
    .toSorted();
  const all = [{ id: "page-turned", date: days[0] }];
  if (days.length === chapters.length) all.push({ id: "the-last-page", date: days.at(-1) });
  return all.filter((badge): badge is { id: string; date: string } => badge.date !== undefined);
}
