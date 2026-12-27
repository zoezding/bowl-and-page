import type { Schemas } from "../api/server";

export type Day = Schemas["Day"];

/** For a day of the server, such as "2027-01-03". */
export const inWords = (date: string, format: Intl.DateTimeFormatOptions) =>
  new Date(date).toLocaleDateString("en-US", { ...format, timeZone: "UTC" });

/** "January 3" stays on one line. */
export const dayAndMonth = (date: string) =>
  inWords(date, { month: "long", day: "numeric" }).replace(" ", "\u00a0");

/** Something sounded serious. Then nobody talks about badges. */
const isHard = (days: Day[]) =>
  days[0]?.stopped !== undefined || days.some(({ entries }) => entries.some(({ help }) => help));

/** What someone on trial has, such as "3 entries and 2 badges". Empty without an entry. */
export function inNumbers(days: Day[]) {
  const entries = days.flatMap((day) => day.entries);
  const badges = new Set(isHard(days) ? [] : entries.flatMap(({ badge }) => badge?.id ?? []));
  return [count(entries.length, "entry", "entries"), count(badges.size, "badge", "badges")]
    .filter(Boolean)
    .join(" and ");
}

export const count = (number: number, one: string, many: string) =>
  number === 0 ? "" : `${number} ${number === 1 ? one : many}`;
