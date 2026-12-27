import { useSyncExternalStore } from "react";
import { drawingOf } from "../badges/drawings";
import { prefersStillness } from "../stillness";

// After a right answer, a copy of the badge peels off its page and flies to its line in the
// contents. Until it lands, the contents don't show it. On a phone the contents aren't beside
// the page, so nothing flies there.

const LENGTH = 850;

let flying: string | undefined;
const listeners = new Set<() => void>();

function set(badge: string | undefined) {
  flying = badge;
  listeners.forEach((listener) => listener());
}

function listen(listener: () => void) {
  listeners.add(listener);
  return () => void listeners.delete(listener);
}

/** The badge that has left its page, or soon will, and isn't in the contents yet. */
export const useFlying = () => useSyncExternalStore(listen, () => flying);

const landingOf = (badge: string) => document.querySelector<HTMLElement>(`[data-lands="${badge}"]`);

/** Call it with a right answer. It says whether the badge is going to fly. */
export function getReady(badge: string): boolean {
  const isBeside = matchMedia("(min-width: 981px) and (min-height: 540px)").matches;
  if (!isBeside || prefersStillness() || !landingOf(badge)) return false;
  set(badge);
  return true;
}

/** It is in the contents now, whether it flew or not. */
export const land = () => set(undefined);

/** Flies from where the badge stands to its line in the contents. Gives back how to stop it. */
export function fly(badge: string, from: HTMLElement): () => void {
  const landing = landingOf(badge);
  if (!landing) {
    land();
    return () => {};
  }
  const start = from.getBoundingClientRect();
  const end = landing.getBoundingClientRect();
  const across = end.left + end.width / 2 - (start.left + start.width / 2);
  const down = end.top + end.height / 2 - (start.top + start.height / 2);

  const picture = document.createElement("img");
  picture.src = drawingOf(badge, "colour") ?? "";
  picture.alt = "";
  Object.assign(picture.style, { width: "100%", height: "100%", display: "block" });
  const copy = document.createElement("div");
  copy.setAttribute("aria-hidden", "true");
  Object.assign(copy.style, {
    position: "fixed",
    zIndex: "50",
    left: `${start.left}px`,
    top: `${start.top}px`,
    width: `${start.width}px`,
    height: `${start.height}px`,
    pointerEvents: "none",
    filter: "drop-shadow(2px 5px 5px rgb(38 36 33 / 0.3))",
  });
  copy.append(picture);
  document.body.append(copy);

  // Across and up have their own pace, so it flies in an arc. It peels off first.
  const steps = 24;
  const size = end.width / start.width;
  const flight = copy.animate(
    Array.from({ length: steps + 1 }, (_, step) => {
      const time = step / steps;
      const way = time * time * (3 - 2 * time);
      const lift = -Math.sin(Math.PI * time) * Math.min(120, Math.abs(across) * 0.22);
      const scale = 1 + (size - 1) * way + 0.12 * Math.sin(Math.PI * Math.min(1, time * 2.4));
      return {
        transform:
          `translate(${across * way}px, ${down * way * way + lift}px) ` +
          `rotate(${-14 * Math.sin(Math.PI * time)}deg) scale(${scale})`,
      };
    }),
    { duration: LENGTH, easing: "linear", fill: "forwards" },
  );
  const stop = () => {
    flight.cancel();
    copy.remove();
    land();
  };
  flight.onfinish = stop;
  return stop;
}
