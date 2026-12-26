// A coloured badge, taken apart for its scene: without the circle around it, and cut into pieces.

export const INK = "#1e2b3a";

/** `[x, y, radius]` is a circle, `[left, top, right, bottom]` a box, and anything longer a shape. */
export type Outline = number[];

interface Layer {
  path: Path2D;
  fill: string;
  fillOpacity: number;
  stroke: string;
  strokeOpacity: number;
  strokeWidth: number;
}

export interface Drawing {
  /** The white shape of the whole badge. */
  base: Path2D;
  background: Path2D;
  backgroundColour: string;
  layers: Layer[];
  /** The badge without its circle, at the size it was last asked for. */
  lifted?: { canvas: HTMLCanvasElement; sharpness: number };
}

/** The badge is 122 wide with its edge. */
const SIZE = 122;

export function newCanvas(width: number, height: number) {
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(1, Math.ceil(width));
  canvas.height = Math.max(1, Math.ceil(height));
  return canvas;
}

export async function readBadge(address: string): Promise<Drawing> {
  const svg = await fetch(address).then((file) => file.text());
  const paths = [
    ...new DOMParser().parseFromString(svg, "image/svg+xml").querySelectorAll("path"),
  ];
  const get = (path: SVGPathElement, name: string) => path.getAttribute(name) ?? "";
  // The order is the white base, the washes, the pencil strokes and the ink.
  const [base, background, ...rest] = paths;
  return {
    base: new Path2D(get(base!, "d")),
    background: new Path2D(get(background!, "d")),
    backgroundColour: get(background!, "fill"),
    layers: rest
      // The strokes of the background are the only ones this wide.
      .filter((path) => get(path, "stroke-width") !== "1.5")
      .map((path) => ({
        path: new Path2D(get(path, "d")),
        fill: get(path, "fill"),
        fillOpacity: Number(get(path, "fill-opacity") || 1),
        stroke: get(path, "stroke"),
        strokeOpacity: Number(get(path, "stroke-opacity") || 1),
        strokeWidth: Number(get(path, "stroke-width")),
      })),
  };
}

/** The badge without its circle, drawn once at the size it will be shown. */
export function lift(badge: Drawing, sharpness: number): HTMLCanvasElement {
  if (badge.lifted?.sharpness === sharpness) return badge.lifted.canvas;
  const canvas = newCanvas(SIZE * sharpness, SIZE * sharpness);
  const pen = canvas.getContext("2d")!;
  pen.scale(sharpness, sharpness);
  pen.translate(1, 1);
  pen.lineJoin = pen.lineCap = "round";

  pen.fillStyle = "#fff";
  pen.fill(badge.base);
  pen.globalCompositeOperation = "destination-out";
  pen.fill(badge.background);
  pen.globalCompositeOperation = "source-over";
  for (const layer of badge.layers) {
    if (layer.fill && layer.fill !== "none") {
      pen.globalAlpha = layer.fillOpacity;
      pen.fillStyle = layer.fill;
      pen.fill(layer.path, "evenodd");
    } else {
      pen.globalAlpha = layer.strokeOpacity;
      pen.strokeStyle = layer.stroke;
      pen.lineWidth = layer.strokeWidth;
      pen.stroke(layer.path);
    }
  }
  pen.globalAlpha = 1;
  rubOutCircle(badge, pen, sharpness);
  badge.lifted = { canvas, sharpness };
  return canvas;
}

/** The circle is the thin ink along the edge. The outlines of things are thicker, so they stay. */
function rubOutCircle(badge: Drawing, pen: CanvasRenderingContext2D, sharpness: number) {
  const zoom = 4;
  const size = SIZE * zoom;
  const pixelsOf = (draw: (pen: CanvasRenderingContext2D) => void) => {
    const pen = newCanvas(size, size).getContext("2d", { willReadFrequently: true })!;
    pen.scale(zoom, zoom);
    pen.translate(1, 1);
    draw(pen);
    return pen.getImageData(0, 0, size, size).data;
  };
  const ink = pixelsOf((pen) => {
    for (const { path, fill } of badge.layers) {
      if (fill.toLowerCase() === INK) pen.fill(path, "evenodd");
    }
  });
  const edge = pixelsOf((pen) => {
    pen.lineWidth = 4.6;
    pen.stroke(badge.base);
  });

  const isInk = new Uint8Array(size * size);
  for (let i = 0; i < size * size; i++) isInk[i] = ink[i * 4 + 3]! > 110 ? 1 : 0;
  // Thin lines disappear when the ink shrinks, and don't come back when it grows again.
  const thick = spread(spread(isInk, size, 3, 0), size, 4, 1);

  const mask = newCanvas(size, size);
  const maskPen = mask.getContext("2d")!;
  const picture = maskPen.createImageData(size, size);
  for (let y = 1; y < size - 1; y++) {
    for (let x = 1; x < size - 1; x++) {
      const i = y * size + x;
      const isNearInk = isInk[i] || isInk[i - 1] || isInk[i + 1] || isInk[i - size] || isInk[i + size];
      if (!thick[i] && edge[i * 4 + 3]! > 60 && isNearInk) picture.data[i * 4 + 3] = 255;
    }
  }
  maskPen.putImageData(picture, 0, 0);
  pen.save();
  pen.setTransform(1, 0, 0, 1, 0, 0);
  pen.globalCompositeOperation = "destination-out";
  pen.drawImage(mask, 0, 0, SIZE * sharpness, SIZE * sharpness);
  pen.restore();
}

/** Lets the ones (`wanted` 1) or the zeros (`wanted` 0) grow by `reach` pixels on every side. */
function spread(source: Uint8Array, size: number, reach: number, wanted: 0 | 1) {
  const along = (from: Uint8Array, step: number) => {
    const to = new Uint8Array(size * size);
    for (let y = reach; y < size - reach; y++) {
      for (let x = reach; x < size - reach; x++) {
        const i = y * size + x;
        let value: 0 | 1 = wanted ? 0 : 1;
        for (let k = -reach; k <= reach; k++) {
          if (Boolean(from[i + k * step]) === Boolean(wanted)) {
            value = wanted;
            break;
          }
        }
        to[i] = value;
      }
    }
    return to;
  };
  return along(along(source, 1), size);
}

export function trace(pen: CanvasRenderingContext2D, outline: Outline) {
  const [a = 0, b = 0, c = 0, d = 0] = outline;
  if (outline.length === 3) {
    pen.moveTo(a + c, b);
    pen.arc(a, b, c, 0, 7);
  } else if (outline.length === 4) {
    pen.rect(a, b, c - a, d - b);
  } else {
    pen.moveTo(a, b);
    for (let i = 2; i < outline.length; i += 2) pen.lineTo(outline[i]!, outline[i + 1]!);
    pen.closePath();
  }
}

export type Box = [left: number, top: number, right: number, bottom: number];

export function boxAround(outlines: Outline[]): Box {
  const xs: number[] = [];
  const ys: number[] = [];
  for (const outline of outlines) {
    if (outline.length === 3) {
      const [x, y, radius] = outline as [number, number, number];
      xs.push(x - radius, x + radius);
      ys.push(y - radius, y + radius);
    } else {
      outline.forEach((value, i) => (i % 2 ? ys : xs).push(value));
    }
  }
  return [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
}
