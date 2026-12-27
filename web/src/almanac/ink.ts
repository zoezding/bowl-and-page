import insideYourBody from "../../../design/canvas/pictures/stamp-inside-your-body.svg";
import shopAndCook from "../../../design/canvas/pictures/stamp-shop-and-cook.svg";
import weighTheEvidence from "../../../design/canvas/pictures/stamp-weigh-the-evidence.svg";
import whatItDoes from "../../../design/canvas/pictures/stamp-what-it-does.svg";
import whatYouCantSee from "../../../design/canvas/pictures/stamp-what-you-cant-see.svg";
import whatsOnThePlate from "../../../design/canvas/pictures/stamp-whats-on-the-plate.svg";
import type { Schemas } from "../api/server";

// The print of a chapter's big stamp. Four numbers always draw the same one, because the grain of the
// ink is never random. It is after design/canvas/Stamp.dc.html.

/** How it was pressed. */
export type Press = Pick<Schemas["ChapterStamp"], "force" | "angle" | "across" | "down">;

export const WINE = "#6e2b34";
/** The print is this wide and high, before it gets the size it has on the page. */
const SIZE = 480;

const drawings = [
  whatsOnThePlate,
  whatItDoes,
  insideYourBody,
  whatYouCantSee,
  shopAndCook,
  weighTheEvidence,
];
const loaded = new Map<number, Promise<HTMLImageElement>>();

/** The drawing of a chapter's stamp, in black. */
export function drawingOfStamp(chapter: number) {
  let drawing = loaded.get(chapter);
  if (!drawing) {
    drawing = new Promise((resolve, reject) => {
      const image = new Image();
      image.onload = () => resolve(image);
      image.onerror = reject;
      image.src = drawings[chapter]!;
    });
    loaded.set(chapter, drawing);
    // Ask again next time.
    drawing.catch(() => loaded.delete(chapter));
  }
  return drawing;
}

export const between = (value: number, low: number, high: number) =>
  Math.min(high, Math.max(low, value));
export const mix = (from: number, to: number, part: number) => from + (to - from) * part;

function sheet() {
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = SIZE;
  return canvas;
}

/** The same row of numbers every time. */
function numbers(seed: number) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let mixed = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    mixed = (mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed)) ^ mixed;
    return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
  };
}

let grain: Float32Array | undefined;

/** Where the ink takes easily and where it doesn't, from 0 to 1 for each pixel. Made once. */
function grainOfInk() {
  if (grain) return grain;
  const next = numbers(21);
  /** Hills of about one size, smooth in between. */
  const hills = (count: number) => {
    const row = count + 1;
    const heights = Float32Array.from({ length: row * row }, next);
    return (x: number, y: number) => {
      const [left, top] = [Math.floor(x * count), Math.floor(y * count)];
      const smooth = (part: number) => part * part * (3 - 2 * part);
      const [right, low] = [smooth(x * count - left), smooth(y * count - top)];
      const at = top * row + left;
      return mix(
        mix(heights[at]!, heights[at + 1]!, right),
        mix(heights[at + row]!, heights[at + row + 1]!, right),
        low,
      );
    };
  };
  const [big, middle, small] = [hills(4), hills(19), hills(150)];
  grain = new Float32Array(SIZE * SIZE);
  for (let down = 0; down < SIZE; down++) {
    for (let across = 0; across < SIZE; across++) {
      const [x, y] = [across / SIZE, down / SIZE];
      grain[down * SIZE + across] = big(x, y) * 0.5 + middle(x, y) * 0.27 + small(x, y) * 0.23;
    }
  }
  return grain;
}

/** A light press leaves gaps, more of them on one side. A long one fills in, and bleeds a little. */
export function inked(drawing: HTMLImageElement, { force, angle }: Press) {
  const field = grainOfInk();
  const print = sheet();
  const onPrint = print.getContext("2d")!;
  const mask = sheet();
  const onMask = mask.getContext("2d")!;
  const taken = onMask.createImageData(SIZE, SIZE);
  const dry = mix(0.63, 0.2, force ** 0.7);
  const [toRight, toBottom] = [Math.cos(angle * 9), Math.sin(angle * 9)];
  for (let down = 0; down < SIZE; down++) {
    for (let across = 0; across < SIZE; across++) {
      const at = down * SIZE + across;
      const lean = (across / SIZE - 0.5) * toRight + (down / SIZE - 0.5) * toBottom;
      const ink = field[at]! - dry + lean * 0.3 * (1 - force);
      taken.data[at * 4 + 3] = between(ink * 9 + 0.5, 0, 1) * 240;
    }
  }
  onMask.putImageData(taken, 0, 0);

  if (force > 0.93) {
    onPrint.globalAlpha = 0.5;
    onPrint.filter = "blur(2px)";
    onPrint.drawImage(drawing, -3, -2, SIZE + 6, SIZE + 6);
    onPrint.filter = "none";
    onPrint.globalAlpha = 1;
  }
  onPrint.drawImage(drawing, 0, 0, SIZE, SIZE);
  onPrint.globalCompositeOperation = "source-in";
  onPrint.fillStyle = WINE;
  onPrint.fillRect(0, 0, SIZE, SIZE);
  onPrint.globalCompositeOperation = "destination-in";
  onPrint.drawImage(mask, 0, 0);
  return print;
}

/** Makes the canvas as sharp as the screen, and answers with its size on the page. */
export function fitCanvas(canvas: HTMLCanvasElement) {
  const { clientWidth: width, clientHeight: height } = canvas;
  const sharpness = Math.min(2, devicePixelRatio || 1);
  canvas.width = Math.round(width * sharpness);
  canvas.height = Math.round(height * sharpness);
  canvas.getContext("2d")!.setTransform(sharpness, 0, 0, sharpness, 0, 0);
  return { width, height };
}

/** How big the stamp is on a page of this size. There is room around it, so nobody presses beside the page. */
export const sizeOfStamp = (width: number, height: number) => Math.min(width * 0.72, height * 0.62);
