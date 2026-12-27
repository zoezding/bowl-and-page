import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useMemo, useSyncExternalStore } from "react";
import { get, patch, type Schemas } from "../api/server";
import { together, type Stickers } from "./together";

// The server keeps the coloured badges. Before there were accounts, they stayed in this browser: the id
// of each one, and the day it was coloured in. Those are still here, and so is one the server can't keep.

type Badges = Schemas["Badges"];

const KEY = "bowl-and-page.stickers";

export const dateOf = (day: string) => new Date(`${day}T00:00`);

const listeners = new Set<() => void>();
let stickers = read();

function read(): Stickers {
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

/** The person's own day, such as `2026-12-26`. */
export function today() {
  const now = new Date();
  const two = (number: number) => String(number).padStart(2, "0");
  return `${now.getFullYear()}-${two(now.getMonth() + 1)}-${two(now.getDate())}`;
}

/** Keeps a badge in this browser only. The day it already has stays. */
function keepHere(badge: string) {
  // Another tab may have added some.
  stickers = { ...stickers, ...read() };
  stickers = { ...stickers, [badge]: stickers[badge] ?? today() };
  try {
    localStorage.setItem(KEY, JSON.stringify(stickers));
  } catch {
    // Then it stays until this tab is closed.
  }
  listeners.forEach((listener) => listener());
}

/** For someone who deletes everything. */
export function forgetStickers() {
  stickers = {};
  try {
    localStorage.removeItem(KEY);
  } catch {
    // Then nothing was kept.
  }
  listeners.forEach((listener) => listener());
}

function listen(listener: () => void) {
  const fromAnotherTab = (event: StorageEvent) => {
    if (event.key !== KEY) return;
    stickers = read();
    listener();
  };
  listeners.add(listener);
  addEventListener("storage", fromAnotherTab);
  return () => {
    listeners.delete(listener);
    removeEventListener("storage", fromAnotherTab);
  };
}

/** What the server knows about them. The book opens without an answer too, so nobody waits long for it. */
export const useBadges = () =>
  useQuery({
    queryKey: ["badges"],
    queryFn: () => get<Badges>("/api/badges", AbortSignal.timeout(3000)),
    // Turning pages doesn't ask every time.
    staleTime: 60_000,
    networkMode: "always",
    retry: false,
  });

/** What they wrote on the latest days with a food. The server leaves out what we don't quote. */
export const useDaysWith = (food: string) =>
  useQuery({
    queryKey: ["badges", food],
    queryFn: () => get<Schemas["Quote"][]>(`/api/foods/${food}`),
    staleTime: 60_000,
    networkMode: "always",
    retry: false,
  });

/** "I don't eat this", and taking that back. */
export function useLeaveOut() {
  const queries = useQueryClient();
  return async (food: string, isLeftOut: boolean) => {
    await patch(`/api/badges/${food}`, { leftOut: isLeftOut } satisfies Schemas["BadgeChange"]);
    await queries.cancelQueries({ queryKey: ["badges"], exact: true });
    queries.setQueryData<Badges>(["badges"], (badges) => {
      if (!badges) return badges;
      const others = badges.leftOut.filter((id) => id !== food);
      return { ...badges, leftOut: isLeftOut ? [...others, food] : others };
    });
  };
}

/** The day each badge was coloured in. The foods they wrote are among them. */
export function useStickers() {
  const here = useSyncExternalStore(listen, () => stickers);
  const { data } = useBadges();
  return useMemo(() => together(here, data?.coloured ?? []), [here, data]);
}

/** The pages an entry brought that are still in pencil, the latest one first. */
export function useWaiting() {
  const stickers = useStickers();
  const { data } = useBadges();
  return (data?.waiting ?? []).filter(({ id }) => !stickers[id]);
}

/** After a right answer in the book. */
export function useColourIn() {
  const queries = useQueryClient();
  return async (id: string, kept?: Schemas["Kept"]) => {
    if (!kept) return keepHere(id);
    // An older answer that is still on its way doesn't know this one.
    await queries.cancelQueries({ queryKey: ["badges"] });
    const before = queries.getQueryData<Badges>(["badges"]);
    const coloured = before?.coloured ?? [];
    queries.setQueryData<Badges>(["badges"], {
      waiting: [],
      leftOut: [],
      ...before,
      coloured: coloured.some((badge) => badge.id === id) ? coloured : [...coloured, { id, date: kept.date }],
      keptUntil: kept.until,
    });
    // Then there may be more. In any case, its page has room to write now.
    queries.invalidateQueries({ queryKey: before ? ["badges", "margin", id] : ["badges"] });
    // An entry in Today may have brought it.
    queries.removeQueries({ queryKey: ["days"] });
  };
}
