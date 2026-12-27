import { useEffect, useState } from "react";

// Every badge. Vite turns each file into an address, and only what a page shows is fetched.
const files = import.meta.glob<string>("../../../content/badges/{outline,colour}/*.svg", {
  query: "?url",
  import: "default",
  eager: true,
});

export type Side = "outline" | "colour";

export const drawingOf = (badge: string, side: Side) =>
  files[`../../../content/badges/${side}/${badge}.svg`];

type Drawings = Record<Side, string>;

/** Those that are here already show at once, also while the paper turns to them. */
const arrived = new Map<string, Drawings>();

/** Both drawings of a badge as SVG text, or null until they are here. */
export function useDrawings(badge: string) {
  const [drawings, setDrawings] = useState<Drawings | null>(() => arrived.get(badge) ?? null);

  useEffect(() => {
    let wanted = true;
    setDrawings(arrived.get(badge) ?? null);
    if (arrived.has(badge)) return;
    const read = (side: Side) => fetch(drawingOf(badge, side)!).then((file) => file.text());
    Promise.all([read("outline"), read("colour")]).then(
      ([outline, colour]) => {
        arrived.set(badge, { outline, colour });
        if (wanted) setDrawings({ outline, colour });
      },
      () => {}, // Without its drawing, the page still asks its question.
    );
    return () => {
      wanted = false;
    };
  }, [badge]);

  return drawings;
}
