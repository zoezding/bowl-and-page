import { useEffect, useRef, type PointerEvent, type ReactNode } from "react";
import { prefersStillness } from "../stillness";
import styles from "./Almanac.module.css";

interface Props {
  className: string;
  isPressed?: boolean;
  isOut?: boolean;
  /** Counts the times it was put in a wrong place. It shakes each time. */
  mistakes?: number;
  /** A click, a tap or the keyboard. */
  onTap: () => void;
  /** Let go over an element with `data-drop`. Gets what that says. */
  onDrop: (place: string) => void;
  children: ReactNode;
}

/** Something that can be dragged to a place, or tapped. */
export function Movable({ className, isPressed, isOut, mistakes = 0, onTap, onDrop, children }: Props) {
  const thing = useRef<HTMLButtonElement>(null);
  const start = useRef<{ x: number; y: number } | null>(null);
  const hasMoved = useRef(false);

  useEffect(() => {
    if (!mistakes || prefersStillness()) return;
    thing.current!.animate(
      [0, -9, 7, -4, 0].map((x) => ({ transform: `translateX(${x}px)` })),
      { duration: 420, easing: "ease-out" },
    );
  }, [mistakes]);

  const down = (event: PointerEvent) => {
    if (event.button || isOut) return;
    start.current = { x: event.clientX, y: event.clientY };
    hasMoved.current = false;
    event.currentTarget.setPointerCapture(event.pointerId);
  };

  const move = (event: PointerEvent) => {
    if (!start.current) return;
    const x = event.clientX - start.current.x;
    const y = event.clientY - start.current.y;
    if (!hasMoved.current && Math.hypot(x, y) < 6) return;
    hasMoved.current = true;
    const { style, dataset } = thing.current!;
    dataset.flying = "true";
    style.translate = `${x}px ${y}px`;
    const place = placeUnder(thing.current!, event);
    for (const one of document.querySelectorAll<HTMLElement>("[data-drop]")) {
      one.dataset.under = String(one === place);
    }
  };

  const up = (event: PointerEvent) => {
    if (!start.current) return;
    start.current = null;
    if (!hasMoved.current) return;
    const { style, dataset } = thing.current!;
    const place = event.type === "pointerup" ? placeUnder(thing.current!, event) : undefined;
    const from = style.translate;
    delete dataset.flying;
    style.translate = "";
    for (const one of document.querySelectorAll<HTMLElement>("[data-under]")) delete one.dataset.under;
    if (place) onDrop(place.dataset.drop!);
    else if (!prefersStillness()) {
      thing.current!.animate([{ translate: from }, { translate: "0px 0px" }], {
        duration: 260,
        easing: "cubic-bezier(0.3, 1.3, 0.5, 1)",
      });
    }
  };

  return (
    <button
      ref={thing}
      type="button"
      className={`${styles.movable} ${className}`}
      aria-pressed={isPressed}
      // Not `disabled`, because then the keyboard would lose its place.
      aria-disabled={isOut}
      onPointerDown={down}
      onPointerMove={move}
      onPointerUp={up}
      onPointerCancel={up}
      onClick={() => {
        // Letting go after a drag is a click too.
        if (hasMoved.current) hasMoved.current = false;
        else if (!isOut) onTap();
      }}
    >
      {children}
    </button>
  );
}

/** The place that lies most under the thing. The finger alone would often be next to it. */
function placeUnder(thing: HTMLElement, { clientX, clientY }: PointerEvent) {
  const box = thing.getBoundingClientRect();
  let best: HTMLElement | undefined;
  let most = 0;
  for (const place of document.querySelectorAll<HTMLElement>("[data-drop]")) {
    const { left, right, top, bottom } = place.getBoundingClientRect();
    if (clientX >= left && clientX <= right && clientY >= top && clientY <= bottom) return place;
    const across = Math.min(right, box.right) - Math.max(left, box.left);
    const down = Math.min(bottom, box.bottom) - Math.max(top, box.top);
    const shared = Math.max(0, across) * Math.max(0, down);
    if (shared > most) {
      most = shared;
      best = place;
    }
  }
  return best;
}
