// Telegram doesn't take SVG, so each drawing of a badge gets a PNG next to the built page:
// `dist/badges/outline/iron.png` and `dist/badges/colour/iron.png`. Run it after `npm run build`,
// which empties `dist` first.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { Resvg } from "@resvg/resvg-js";

const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const drawings = "../content/badges/";
const paper = read("../design/palette.css").match(/--paper:\s*(#[0-9a-f]{6})/)[1];

let count = 0;
for (const { id, kind } of JSON.parse(read(`${drawings}badges.json`))) {
  // Only a knowledge badge starts in pencil.
  for (const side of kind === "knowledge" ? ["outline", "colour"] : ["colour"]) {
    const folder = new URL(`dist/badges/${side}/`, import.meta.url);
    mkdirSync(folder, { recursive: true });
    // Without a background, some of Telegram's apps make it black.
    const picture = new Resvg(read(`${drawings}${side}/${id}.svg`), {
      background: paper,
      fitTo: { mode: "width", value: 512 },
    });
    writeFileSync(new URL(`${id}.png`, folder), picture.render().asPng());
    count++;
  }
}
console.log(`Made ${count} pictures of badges`);
