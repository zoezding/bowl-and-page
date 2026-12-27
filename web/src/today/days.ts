import type { Schemas } from "../api/server";

export type Day = Schemas["Day"];

/** For a day of the server, such as "2027-01-03". */
export const inWords = (date: string, format: Intl.DateTimeFormatOptions) =>
  new Date(date).toLocaleDateString("en-US", { ...format, timeZone: "UTC" });

/** "January 3" stays on one line. */
export const dayAndMonth = (date: string) =>
  inWords(date, { month: "long", day: "numeric" }).replace(" ", "\u00a0");

/** "Sunday, January 3" */
export const weekdayAndDate = (date: string) =>
  inWords(date, { weekday: "long", month: "long", day: "numeric" });

/**
 * Where the book opens: at today. When there is nothing left to write, or right after signing in, at the
 * latest day with an entry.
 */
export const opensAt = ([today, latest]: Day[], isDone: boolean) =>
  isDone && today?.entries.length === 0 && latest ? latest.date : "today";

/** Something sounded serious. Then nobody talks about badges. */
export const isHard = (days: Day[]) =>
  days[0]?.stopped !== undefined || days.some(({ entries }) => entries.some(({ help }) => help));

/** How many entries there are. One about two days is on both. */
export const entriesIn = (days: Day[]) => new Set(days.flatMap(({ entries }) => entries.map(({ id }) => id))).size;

/** Every badge these days brought, the first one first. */
export function badgesIn(days: Day[]) {
  if (isHard(days)) return [];
  const all = days.toReversed().flatMap(({ entries }) => entries.flatMap(({ badge }) => badge ?? []));
  return [...new Map(all.map((badge) => [badge.id, badge])).values()];
}

/**
 * After a right answer. The same badge can stand beside more than one entry, and only the one they answered
 * has the word they learned.
 */
export const colourIn = (
  days: Day[],
  id: string,
  badge: string,
  { learned, ...coloured }: NonNullable<Schemas["EntryBadge"]["coloured"]>,
): Day[] =>
  days.map((day) => ({
    ...day,
    entries: day.entries.map((entry) =>
      entry.badge?.id === badge
        ? { ...entry, badge: { ...entry.badge, coloured: entry.id === id ? { ...coloured, learned } : coloured } }
        : entry,
    ),
  }));

/** What someone on trial has, such as "3 entries and 2 badges". Empty without an entry. */
export const inNumbers = (days: Day[]) =>
  [count(entriesIn(days), "entry", "entries"), count(badgesIn(days).length, "badge", "badges")]
    .filter(Boolean)
    .join(" and ");

export const count = (number: number, one: string, many: string) =>
  number === 0 ? "" : `${number} ${number === 1 ? one : many}`;
