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
const isHard = (days: Day[]) =>
  days[0]?.stopped !== undefined || days.some(({ entries }) => entries.some(({ help }) => help));

/** What someone on trial has, such as "3 entries and 2 badges". Empty without an entry. */
export function inNumbers(days: Day[]) {
  const all = days.flatMap((day) => day.entries);
  // One about two days is on both.
  const entries = new Set(all.map(({ id }) => id));
  const badges = new Set(isHard(days) ? [] : all.flatMap(({ badge }) => badge?.id ?? []));
  return [count(entries.size, "entry", "entries"), count(badges.size, "badge", "badges")]
    .filter(Boolean)
    .join(" and ");
}

export const count = (number: number, one: string, many: string) =>
  number === 0 ? "" : `${number} ${number === 1 ? one : many}`;
