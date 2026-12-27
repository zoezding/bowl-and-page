import type { Schemas } from "../api/server";

/** With more than this, they would be too small to tell apart. */
const MOST = 8;

/**
 * Which entries have their foods stand on the page, from morning to evening. When it's too much, the earliest
 * ones stop. The one they look at always stays.
 */
export function standing<E extends Pick<Schemas["Entry"], "id" | "foods">>(entries: E[], lookedAt?: string): E[] {
  const looked = entries.find(({ id }) => id === lookedAt);
  let room = MOST - (looked?.foods?.length ?? 0);
  const last = entries.findLastIndex((entry) => entry !== looked && (room -= entry.foods?.length ?? 0) < 0);
  return entries.filter((entry, i) => entry.foods?.length && (entry === looked || i > last));
}
