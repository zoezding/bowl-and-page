import type { Schemas } from "../api/server";

const DAY = 24 * 60 * 60 * 1000;
const inWords = (day: string, format: Intl.DateTimeFormatOptions) =>
  new Date(day).toLocaleDateString("en-US", { ...format, timeZone: "UTC" });

/** "today", then the name of the day for the past seven days, then "January 4". */
export function when(day: string, today: string) {
  const ago = (Date.parse(today) - Date.parse(day)) / DAY;
  if (ago === 0) return "today";
  return inWords(day, ago > 0 && ago < 7 ? { weekday: "long" } : { month: "long", day: "numeric" });
}

/** Where a page that waits came from: "From today’s beef noodle soup, ". Its name comes right after. */
export function whereFrom({ heard, meal }: Schemas["WaitingBadge"], today: string) {
  if (heard) return "From what you heard, ";
  return meal ? `From ${when(meal.date, today)}’s ${meal.name}, ` : "From what you wrote, ";
}

/** “You had this on Thursday: “Avocado toast””. What they wrote stays as it is, so it gets no full stop. */
export function latestLine({ latest, isMeal }: Schemas["Margin"], today: string) {
  if (!latest) return "";
  const day = when(latest.date, today);
  return `You ${isMeal ? "had" : "wrote"} this ${day === "today" ? day : `on ${day}`}: “${latest.words}”`;
}

/** "Thu, Jan 7" */
export const shortDay = (day: string) => inWords(day, { weekday: "short", month: "short", day: "numeric" });
