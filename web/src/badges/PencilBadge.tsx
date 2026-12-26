import { useEffect, useRef } from "react";
import { prefersStillness } from "../stillness";

// Written again from design/motion/PencilBadge.jsx. It takes a coloured badge apart,
// stroke by stroke, and draws it back over its outline in the same order.

const SVG = "http://www.w3.org/2000/svg";
const DRAWING_MS = 2600;
const LEAD = "#1e2b3a";

function add(parent: SVGElement, name: string, attributes: Record<string, string | number>) {
  const element = document.createElementNS(SVG, name) as SVGGraphicsElement;
  for (const [key, value] of Object.entries(attributes)) element.setAttribute(key, String(value));
  parent.append(element);
  return element;
}

const pathsIn = (svg: string) => [
  ...new DOMParser().parseFromString(svg, "image/svg+xml").querySelectorAll("path"),
];

const between = (value: number, low: number, high: number) => Math.min(high, Math.max(low, value));

interface Stroke {
  path: SVGPathElement;
  length: number;
  from: DOMPoint;
  to: DOMPoint;
  colour: string;
  /** Both are parts of the whole drawing, from 0 to 1. */
  start: number;
  duration: number;
}

interface Wash {
  path: SVGPathElement;
  colour: string;
  start: number;
  end: number;
}

/** Puts every part of the badge in the picture, hidden until its turn. */
function takeApart(svg: SVGSVGElement, outline: string, colour: string) {
  svg.replaceChildren();
  for (const path of pathsIn(outline)) svg.append(document.importNode(path, true));

  const paint = add(svg, "g", {});
  const strokes: Stroke[] = [];
  const washes: Wash[] = [];
  const ink: SVGPathElement[] = [];

  // The first path is the white base, which the outline has too.
  for (const source of pathsIn(colour).slice(1)) {
    const get = (name: string) => source.getAttribute(name) ?? "";
    if (get("fill") === "none") {
      // One path holds many strokes, and each starts with an M.
      for (const d of get("d").split(/(?=M)/)) {
        const path = add(paint, "path", {
          d,
          fill: "none",
          stroke: get("stroke"),
          "stroke-width": get("stroke-width"),
          "stroke-opacity": get("stroke-opacity") || 1,
          "stroke-linecap": "round",
        }) as SVGPathElement;
        const length = path.getTotalLength();
        path.style.strokeDasharray = `${length} ${length + 4}`;
        strokes.push({
          path,
          length,
          from: path.getPointAtLength(0),
          to: path.getPointAtLength(length),
          colour: get("stroke"),
          start: 0,
          duration: 0,
        });
      }
    } else {
      const path = document.importNode(source, true);
      if (get("fill-opacity")) {
        paint.append(path);
        washes.push({ path, colour: get("fill"), start: 0, end: 0.3 });
      } else {
        svg.append(path);
        ink.push(path);
      }
    }
  }

  // A longer stroke takes longer, but not in proportion, so it looks like a hand.
  let time = 0;
  for (const stroke of strokes) {
    stroke.start = time;
    stroke.duration = 1 + stroke.length / 9;
    time += stroke.duration * 0.55;
  }
  const total = time + 6;
  for (const stroke of strokes) {
    stroke.start /= total;
    stroke.duration /= total;
  }
  // A wash comes in while the strokes of its colour are drawn.
  for (const wash of washes) {
    const same = strokes.filter((stroke) => stroke.colour === wash.colour);
    if (same.length > 0) {
      wash.start = same[0]!.start;
      wash.end = same[same.length - 1]!.start + 0.02;
    }
  }

  const pencil = add(svg, "g", { visibility: "hidden" });
  const edge = { stroke: LEAD, "stroke-width": 1.3, "stroke-linejoin": "round" };
  add(pencil, "path", { d: "M0 0l3.4-9.6 6.6 5z", fill: "#f3d9b1", ...edge });
  const body = add(pencil, "path", { d: "M3.4-9.6l24-31.6 6.6 5L10-4.6z", ...edge });
  const tip = add(pencil, "path", { d: "M0 0l1.3-3.7 2.5 1.9z" });

  /** Shows the drawing as it is at `now`, from 0 to 1. */
  const show = (now: number) => {
    for (const { path, length, start, duration } of strokes) {
      const drawn = between((now - start) / duration, 0, 1);
      path.style.visibility = drawn > 0 ? "visible" : "hidden";
      path.style.strokeDashoffset = String(length * (1 - drawn));
    }
    for (const { path, start, end } of washes) {
      path.style.opacity = String(between((now - start) / (end - start || 1), 0, 1));
    }
    const last = between((now - 0.86) / 0.14, 0, 1);
    for (const path of ink) path.style.opacity = String(last * last * (3 - 2 * last));
  };

  let x = 60;
  let y = 40;
  const movePencil = (now: number) => {
    const stroke = strokes.findLast((one) => one.start <= now) ?? strokes[0];
    if (!stroke || now >= 1) {
      pencil.setAttribute("visibility", "hidden");
      return;
    }
    const along = Math.min(1, (now - stroke.start) / stroke.duration);
    // It follows the stroke a little late, the way a hand does.
    x += (stroke.from.x + (stroke.to.x - stroke.from.x) * along - x) * 0.42;
    y += (stroke.from.y + (stroke.to.y - stroke.from.y) * along - y) * 0.42;
    const leaving = Math.max(0, (now - 0.9) / 0.1);
    body.setAttribute("fill", stroke.colour);
    tip.setAttribute("fill", stroke.colour);
    pencil.setAttribute("visibility", "visible");
    pencil.setAttribute("opacity", String(1 - leaving));
    pencil.setAttribute(
      "transform",
      `translate(${x + leaving * 26} ${y - leaving * 26}) rotate(${(x - 60) * 0.12})`,
    );
  };

  return { show, movePencil };
}

interface Props {
  outline: string;
  colour: string;
  label: string;
  /** "now" lets the pencil do it. "already" shows the end at once. */
  coloured: "no" | "now" | "already";
  onColoured: () => void;
}

export function PencilBadge({ outline, colour, label, coloured, onColoured }: Props) {
  const svg = useRef<SVGSVGElement>(null);
  const done = useRef(onColoured);
  useEffect(() => {
    done.current = onColoured;
  });

  useEffect(() => {
    const { show, movePencil } = takeApart(svg.current!, outline, colour);
    if (coloured === "no") {
      show(0);
      return;
    }
    if (coloured === "already" || prefersStillness()) {
      show(1);
      if (coloured === "now") done.current();
      return;
    }

    let frame = 0;
    let began: number | undefined;
    const step = (time: number) => {
      began ??= time;
      const now = Math.min(1, (time - began) / DRAWING_MS);
      show(now);
      movePencil(now);
      if (now < 1) frame = requestAnimationFrame(step);
      else done.current();
    };
    show(0);
    frame = requestAnimationFrame(step);
    return () => cancelAnimationFrame(frame);
  }, [outline, colour, coloured]);

  return <svg ref={svg} viewBox="-10 -10 140 140" role="img" aria-label={label} />;
}
