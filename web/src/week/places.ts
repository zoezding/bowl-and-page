import { widthOf } from "../pictures";
import type { Standing } from "./looking";

// After SPOTS in design/canvas/Week-Web and Week-Phone.

/** How far across in percent, how far in front of the wall, and how tall. */
type Spot = [across: number, front: number, tall: number];

/** On a fold. By how many meals the day has, and how many more foods stand there. */
const ON_A_FOLD: Record<string, Spot[]> = {
  "1+0": [[50, 22, 136]],
  "1+1": [[37, 12, 116], [75, 32, 72]],
  "1+2": [[48, 8, 112], [22, 32, 60], [77, 36, 62]],
  "1+3": [[48, 8, 112], [19, 30, 60], [81, 30, 60], [50, 46, 46]],
  "2+0": [[29, 14, 98], [72, 22, 96]],
  "2+1": [[28, 10, 92], [72, 12, 92], [50, 42, 56]],
  "2+2": [[28, 10, 90], [72, 10, 90], [24, 40, 50], [74, 42, 50]],
  "3+0": [[20, 12, 92], [50, 8, 106], [80, 14, 90]],
  "3+1": [[20, 12, 92], [50, 8, 106], [80, 14, 90], [35, 44, 54]],
};

/** In a row on a phone, by how many there are. Here the second number goes down from the top of the row. */
const IN_A_ROW: Spot[][] = [
  [],
  [[68, 98, 92]],
  [[40, 92, 70], [97, 98, 64]],
  [[34, 74, 58], [96, 76, 58], [64, 101, 54]],
  [[34, 66, 50], [97, 67, 50], [38, 101, 50], [99, 101, 50]],
];

/** Where each food of a day stands, as custom properties for the styles. */
export function placesOf({ meals, more }: { meals: Standing[]; more: Standing[] }) {
  const all = [...meals, ...more];
  return new Map(
    all.map(({ key, badge }, i) => {
      const [across, front, tall] = ON_A_FOLD[`${meals.length}+${more.length}`]![i]!;
      const [x, y, height] = IN_A_ROW[all.length]![i]!;
      // Wide ones are lower, or a fish would be huge.
      const ratio = widthOf(badge);
      const size = Math.min(1, (1.05 / ratio) ** 0.7);
      return [key, {
        "--ratio": ratio, "--i": i,
        "--across": `${across}%`, "--front": front, "--tall": tall * size,
        "--x": `${x}px`, "--y": `${y}px`, "--height": `${height * size}px`,
      }];
    }),
  );
}
