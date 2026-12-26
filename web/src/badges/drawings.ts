import { useEffect, useState } from "react";

// The badges of the first chapter, and the six that food can bring for now.
// Vite turns each file into an address.
const files = import.meta.glob<string>(
  [
    "../../../content/badges/{outline,colour}/{vegetables-and-fruits,grain-foods,protein-foods}.svg",
    "../../../content/badges/{outline,colour}/{oils-sauces-and-spreads,drinks-count}.svg",
    "../../../content/badges/{outline,colour}/{taking-a-dish-apart,the-plate-picture}.svg",
    "../../../content/badges/{outline,colour}/{iron,water,fats,bones,colours,the-route}.svg",
  ],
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
