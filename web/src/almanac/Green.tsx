import { useEffect, useRef, type PointerEvent, type RefObject } from "react";
import { prefersStillness } from "../stillness";
import styles from "./Almanac.module.css";

// Written again from RUB in design/canvas/Notes-Web. Green pencil lies over one sentence,
// until enough of it is rubbed off.

const STROKES = ["#6b8650", "#8fa974", "#5e7946", "#9db583"];
/** The green goes by itself once this much of it is gone. */
const ENOUGH = 0.62;

interface Line {
  x: number;
  y: number;
  width: number;
  height: number;
}

interface Props {
  /** What the green lies over. It has to be inside the element around this one. */
  sentence: RefObject<HTMLElement | null>;
  /** Someone pressed the button instead of rubbing. */
  isGoing: boolean;
  onGone: () => void;
}

export function Green({ sentence, isGoing, onGone }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const lines = useRef<Line[]>([]);
  const rubbed = useRef(new Set<string>());
  const last = useRef<[number, number] | null>(null);
  const isLeaving = useRef(false);

  useEffect(() => {
    const paper = canvas.current!.parentElement!;
    const draw = () => {
      // Safari measures the paper once more when its page has just gone.
      if (!canvas.current || !sentence.current) return;
      lines.current = colourIn(canvas.current, paper, sentence.current);
      rubbed.current.clear();
    };
    const sizes = new ResizeObserver(draw);
    sizes.observe(paper);
    document.fonts.ready.then(draw);
    return () => sizes.disconnect();
  }, [sentence]);

  const leave = () => {
    if (isLeaving.current) return;
    isLeaving.current = true;
    if (prefersStillness()) return onGone();
    const fading = canvas.current!.animate([{ opacity: 1 }, { opacity: 0 }], {
      duration: 420,
      easing: "ease-out",
      fill: "forwards",
    });
    fading.onfinish = onGone;
  };

  useEffect(() => {
    if (isGoing) leave();
  }, [isGoing]);

  const placeOf = (event: PointerEvent): [number, number] => {
    const box = canvas.current!.getBoundingClientRect();
    return [event.clientX - box.left, event.clientY - box.top];
  };

  const rub = (event: PointerEvent) => {
    if (!last.current) return;
    const here = placeOf(event);
    wipe(canvas.current!, last.current, here);
    for (const [x, y] of between(last.current, here)) {
      lines.current.forEach((line, index) => {
        const isOver =
          x >= line.x && x <= line.x + line.width && y >= line.y - 3 && y <= line.y + line.height + 3;
        if (isOver) rubbed.current.add(`${index}:${Math.floor((x - line.x) / 18)}`);
      });
    }
    last.current = here;
    const all = lines.current.reduce((sum, line) => sum + Math.ceil(line.width / 18), 0);
    if (rubbed.current.size > all * ENOUGH) leave();
  };

  return (
    <canvas
      ref={canvas}
      className={styles.green}
      aria-hidden="true"
      // Rubbing must not select the words underneath.
      onMouseDown={(event) => event.preventDefault()}
      onPointerDown={(event) => {
        if (event.button) return;
        event.currentTarget.setPointerCapture(event.pointerId);
        last.current = placeOf(event);
        rub(event);
      }}
      onPointerMove={rub}
      onPointerUp={() => (last.current = null)}
      onPointerCancel={() => (last.current = null)}
    />
  );
}

/** Puts the canvas over the sentence and covers each of its lines. Gives back those lines. */
function colourIn(canvas: HTMLCanvasElement, paper: HTMLElement, sentence: HTMLElement): Line[] {
  const origin = paper.getBoundingClientRect();
  const boxes = [...sentence.getClientRects()].filter((box) => box.width > 1);
  const lines = boxes.map((box) => ({
    x: box.left - origin.left - 4,
    y: box.top - origin.top,
    width: box.width + 8,
    height: box.height,
  }));
  if (lines.length === 0) return [];
  const left = Math.min(...lines.map((line) => line.x));
  const top = Math.min(...lines.map((line) => line.y)) - 2;
  const width = Math.max(...lines.map((line) => line.x + line.width)) - left;
  const height = Math.max(...lines.map((line) => line.y + line.height)) + 4 - top;
  for (const line of lines) {
    line.x -= left;
    line.y -= top;
  }

  // Only the lines themselves are covered, so the words next to them stay free.
  const shape = lines.map(
    (line) => `M${line.x} ${line.y - 2}h${line.width}v${line.height + 4}h${-line.width}z`,
  );
  Object.assign(canvas.style, {
    left: `${left}px`,
    top: `${top}px`,
    width: `${width}px`,
    height: `${height}px`,
    clipPath: `path("${shape.join("")}")`,
  });
  const sharpness = Math.min(2, devicePixelRatio);
  canvas.width = width * sharpness;
  canvas.height = height * sharpness;
  const pen = canvas.getContext("2d")!;
  pen.scale(sharpness, sharpness);
  pen.lineCap = "round";

  // The same green every time, so the page looks the same when you come back.
  let seed = 7;
  const chance = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (const { x, y, width, height } of lines) {
    pen.globalAlpha = 1;
    pen.fillStyle = "#7f9a63";
    pen.beginPath();
    pen.moveTo(x, y + 3);
    for (let along = 0; along <= width; along += 8) pen.lineTo(x + along, y + chance() * 3);
    for (let along = width; along >= 0; along -= 8) {
      pen.lineTo(x + along, y + height - chance() * 3);
    }
    pen.fill();
    pen.globalAlpha = 0.55;
    for (let stroke = 0; stroke < width / 2; stroke++) {
      const length = 6 + chance() * 11;
      const rise = length * 0.8;
      const startX = x + 2 + chance() * (width - length - 4);
      const startY = y + rise + 2 + chance() * (height - rise - 4);
      pen.strokeStyle = STROKES[stroke % 4]!;
      pen.lineWidth = 1 + chance() * 1.3;
      pen.beginPath();
      pen.moveTo(startX, startY);
      pen.lineTo(startX + length, startY - rise);
      pen.stroke();
    }
  }
  return lines;
}

/** One stroke of the eraser. */
function wipe(canvas: HTMLCanvasElement, from: [number, number], to: [number, number]) {
  const pen = canvas.getContext("2d")!;
  pen.globalCompositeOperation = "destination-out";
  pen.globalAlpha = 0.8;
  for (let bristle = 0; bristle < 6; bristle++) {
    const x = (Math.random() - 0.5) * 22;
    const y = (Math.random() - 0.5) * 22;
    pen.lineWidth = 8 + Math.random() * 6;
    pen.beginPath();
    pen.moveTo(from[0] + x, from[1] + y);
    pen.lineTo(to[0] + x, to[1] + y);
    pen.stroke();
  }
  pen.globalCompositeOperation = "source-over";
}

/** Places on the way from one to the other, 6 pixels apart. */
function between([ax, ay]: [number, number], [bx, by]: [number, number]) {
  const steps = Math.ceil(Math.hypot(bx - ax, by - ay) / 6) || 1;
  return Array.from({ length: steps + 1 }, (_, step): [number, number] => [
    ax + ((bx - ax) * step) / steps,
    ay + ((by - ay) * step) / steps,
  ]);
}
