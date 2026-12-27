import { useSyncExternalStore } from "react";

// Until there is a database, the coloured badges stay in this browser: the id of each
// one, and the day it was coloured in. Nothing is stored before the first right answer.

type Stickers = Record<string, string>;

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

/** Keeps a badge that was just coloured in. The day it already has stays. */
export function keep(badge: string) {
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

/** The day each badge was coloured in. */
export const useStickers = () => useSyncExternalStore(listen, () => stickers);
