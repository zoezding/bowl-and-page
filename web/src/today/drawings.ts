import { useEffect, useState } from "react";

// The six badges that food can bring. Vite turns each file into an address.
const files = import.meta.glob<string>(
  "../../../content/badges/{outline,colour}/{iron,water,fats,bones,colours,the-route}.svg",
  { query: "?url", import: "default", eager: true },
);

export type Side = "outline" | "colour";

export const drawingOf = (badge: string, side: Side) =>
  files[`../../../content/badges/${side}/${badge}.svg`];

/** Both drawings of a badge as SVG text, or null until they are here. */
export function useDrawings(badge: string) {
  const [drawings, setDrawings] = useState<Record<Side, string> | null>(null);

  useEffect(() => {
    let wanted = true;
    setDrawings(null);
    const read = (side: Side) => fetch(drawingOf(badge, side)!).then((file) => file.text());
    Promise.all([read("outline"), read("colour")]).then(
      ([outline, colour]) => wanted && setDrawings({ outline, colour }),
      () => {}, // Without its drawing, the page still asks its question.
    );
    return () => {
      wanted = false;
    };
  }, [badge]);

  return drawings;
}
