import type { Schemas } from "../api/server";

type Entry = Schemas["WeekEntry"];

const MEALS = ["breakfast", "lunch", "dinner"] as const;
/** The rows of a week on paper. What isn't about eating comes last. */
export const ROWS = [...MEALS, "snacks", "also written"] as const;
export type Row = (typeof ROWS)[number];

/** Further from all three meals than this, in minutes, something is a snack. */
const NEAR = 120;
const DAY = 24 * 60;

function apart(a: string, b: string) {
  const [one, other] = [a, b].map((clock) => {
    const [hours, minutes] = clock.split(":").map(Number);
    return hours! * 60 + minutes!;
  });
  const minutes = Math.abs(one! - other!);
  // 23:30 and 0:30 are an hour apart.
  return Math.min(minutes, DAY - minutes);
}

/** A meal is the one whose usual time is the closest. Settings has those times. */
function rowAt(time: string, mealtimes: Schemas["Mealtimes"]): Row {
  const [closest] = MEALS.toSorted((a, b) => apart(time, mealtimes[a]) - apart(time, mealtimes[b]));
  return apart(time, mealtimes[closest!]) <= NEAR ? closest! : "snacks";
}

/** An entry about breakfast and lunch is in both rows, each time with the time of that meal. */
export function placesOf({ time, meals }: Entry, mealtimes: Schemas["Mealtimes"]) {
  const places = new Map<Row, string>();
  for (const meal of meals) {
    const row = rowAt(meal.time, mealtimes);
    if (!places.has(row)) places.set(row, meal.time);
  }
  return places.size > 0 ? places : places.set("also written", time);
}
