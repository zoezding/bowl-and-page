import { prefersStillness } from "../stillness";
import { between, drawingOfStamp, fitCanvas, inked, mix, sizeOfStamp, WINE, type Press } from "./ink";

// The wooden stamp that someone holds down and lets go, drawn on a plain canvas. How long they hold it
// is how much ink there is. It is after design/canvas/Stamp.dc.html.

const LINE = "#1e2b3a";
const WOOD = "#c99763";
const NECK = "#a87446";
/** Seconds until it is as full as it gets. */
const FULL = 1.1;
/** One press that needs no holding. */
const EVEN = { force: 0.85, angle: -0.09 };

interface Pointer {
  clientX: number;
  clientY: number;
}

/**
 * @param isAgain It comes down from further up.
 * @param onPress Once the wood is gone and only the print is left.
 */
export function handStamp(
  canvas: HTMLCanvasElement,
  chapter: number,
  isAgain: boolean,
  onPress: (press: Press) => void,
) {
  const paper = canvas.getContext("2d")!;
  let width = 0;
  let height = 0;
  let size = 0;
  /** Where it is, and where it wants to be. */
  let [x, y, toX, toY] = [0, 0, 0, 0];
  let swing = 0;
  /** 0 on the paper, 1 in the air. */
  let above = isAgain ? 1.7 : 1;
  let isHeld = false;
  /** How long it was held, from 0 to 1. */
  let held = 0;
  let turn = 0;
  let shake = 0;
  let pressed: Press | undefined;
  let print: HTMLCanvasElement | undefined;
  /** How much of the wood has gone after pressing. */
  let gone = 0;
  let drawing: HTMLImageElement | undefined;
  let frame = 0;
  let before = 0;
  let isOver = false;
  let done = 0;

  const rest = () => {
    if (isHeld || pressed) return;
    [toX, toY] = [width * 0.5, height * 0.6];
    wake();
  };

  function fit() {
    ({ width, height } = fitCanvas(canvas));
    size = sizeOfStamp(width, height);
    [x, y] = [toX, toY] = [width * 0.5, height * 0.6];
    paint();
  }

  /** The place under the pointer, but never so far out that the print would be cut off. */
  function under({ clientX, clientY }: Pointer) {
    const { left, top } = canvas.getBoundingClientRect();
    const edge = size / 2 + 4;
    return [
      between(clientX - left, edge, width - edge),
      between(clientY - top, edge, height - edge),
    ] as const;
  }

  function wake() {
    if (frame || isOver || !width) return;
    before = performance.now();
    frame = requestAnimationFrame(tick);
  }

  function tick(now: number) {
    frame = 0;
    const seconds = Math.min(0.034, (now - before) / 1000 || 0.016);
    before = now;
    x += (toX - x) * 0.3;
    y += (toY - y) * 0.3;
    swing = mix(swing, toX - x, 0.2);
    const goal = isHeld ? 0 : pressed ? 1.6 : 1;
    above += (goal - above) * (isHeld ? 0.42 : 0.14);
    if (isHeld && above < 0.06) {
      if (held === 0) shake = 1;
      held = Math.min(1, held + seconds / FULL);
    }
    if (pressed) gone = Math.min(1, gone + seconds / 0.3);
    shake *= 0.82;
    canvas.style.translate =
      shake > 0.02 ? `${(Math.sin(shake * 40) * shake * 3).toFixed(1)}px ${(shake * 4).toFixed(1)}px` : "";
    paint();
    const isMoving =
      Math.abs(goal - above) > 0.004 || Math.abs(toX - x) + Math.abs(toY - y) > 0.3 || shake > 0.02;
    if (isHeld || (pressed ? gone < 1 : isMoving)) frame = requestAnimationFrame(tick);
  }

  function paint() {
    paper.clearRect(0, 0, width, height);
    if (pressed && print) {
      paper.save();
      paper.translate(pressed.across * width, pressed.down * height);
      paper.rotate(pressed.angle);
      paper.drawImage(print, -size / 2, -size / 2, size, size);
      paper.restore();
    }
    if (!pressed) {
      // Where it goes.
      paper.save();
      paper.strokeStyle = "#8a6f33";
      paper.lineWidth = 2;
      paper.lineCap = "round";
      paper.setLineDash([7, 8]);
      paper.beginPath();
      paper.arc(width * 0.5, height * 0.6, size * 0.5, 0, 7);
      paper.stroke();
      paper.restore();
    }
    if (gone < 1) drawWood();
  }

  function drawWood() {
    const half = size * 0.47;
    const air = between(above, 0, 1);
    const isDown = isHeld && above < 0.1;
    const scale = size / 260;
    paper.save();
    paper.globalAlpha = 1 - gone;

    // Its shadow
    paper.save();
    paper.globalAlpha *= mix(0.34, 0.15, air);
    paper.fillStyle = "#2c2015";
    paper.beginPath();
    paper.ellipse(
      x + air * size * 0.1,
      y + size * 0.3 + air * size * 0.08,
      half * mix(1.02, 1.1, air),
      size * mix(0.1, 0.12, air),
      0,
      0,
      7,
    );
    paper.fill();
    paper.restore();

    paper.save();
    paper.translate(x, y + size * 0.3 - above * size * 0.3);
    paper.rotate(between(swing * 0.004, -0.16, 0.16) * air);
    paper.scale(1, isDown ? 1 - 0.03 * Math.min(1, held * 3) : 1);
    /** A piece with four corners, narrower at the top or at the bottom. */
    const block = (colour: string, top: number, bottom: number, upper: number, lower: number) => {
      const shape = new Path2D();
      shape.moveTo(-half * upper, size * top);
      shape.lineTo(half * upper, size * top);
      shape.lineTo(half * lower, size * bottom);
      shape.lineTo(-half * lower, size * bottom);
      shape.closePath();
      crayon(shape, colour, [-size, size * top, size, size * bottom], scale);
    };
    block(WINE, -0.07, 0, 1, 0.985);
    block(WOOD, -0.24, -0.07, 0.98, 1);
    block(NECK, -0.36, -0.24, 0.2, 0.3);
    const knob = new Path2D();
    knob.moveTo(-half * 0.17, -size * 0.35);
    knob.bezierCurveTo(-half * 0.62, -size * 0.52, -half * 0.5, -size * 0.86, 0, -size * 0.86);
    knob.bezierCurveTo(half * 0.5, -size * 0.86, half * 0.62, -size * 0.52, half * 0.17, -size * 0.35);
    knob.closePath();
    crayon(knob, WOOD, [-half, -size * 0.88, half, -size * 0.34], scale);
    // The light on it
    paper.strokeStyle = "#ffffffc0";
    paper.lineWidth = 7 * scale;
    paper.lineCap = "round";
    paper.beginPath();
    paper.arc(0, -size * 0.63, half * 0.3, 3.4, 4.4);
    paper.stroke();
    paper.restore();

    if (isDown) {
      // How full it is by now
      const [ringX, ringY] = [Math.min(x + size * 0.36, width - 26), Math.max(28, y - size * 0.42)];
      paper.beginPath();
      paper.arc(ringX, ringY, 21, 0, 7);
      paper.fillStyle = "#faf9f6";
      paper.fill();
      paper.strokeStyle = WINE;
      paper.lineWidth = 6;
      paper.lineCap = "round";
      paper.beginPath();
      paper.arc(ringX, ringY, 13, -Math.PI / 2, -Math.PI / 2 + held * Math.PI * 2);
      paper.stroke();
    }
    paper.restore();
  }

  /** Coloured pencil, the way the badges are drawn: white, a thin wash, slanted strokes, then the outline. */
  function crayon(
    shape: Path2D,
    colour: string,
    [left, top, right, bottom]: [number, number, number, number],
    scale: number,
  ) {
    const tall = bottom - top;
    paper.save();
    paper.fillStyle = "#fff";
    paper.fill(shape);
    paper.clip(shape);
    paper.fillStyle = `${colour}c0`;
    paper.fillRect(left, top, right - left, tall);
    paper.strokeStyle = colour;
    paper.lineWidth = 2.1 * scale;
    paper.lineCap = "round";
    paper.beginPath();
    for (let at = left - tall * 0.62; at < right; at += 6.5 * scale) {
      paper.moveTo(at, bottom);
      paper.lineTo(at + tall * 0.62, top);
    }
    paper.stroke();
    paper.restore();
    paper.strokeStyle = LINE;
    paper.lineWidth = 2.8 * scale;
    paper.lineJoin = paper.lineCap = "round";
    paper.stroke(shape);
  }

  function put(force: number, angle: number) {
    const press = { force, angle, across: x / width, down: y / height };
    pressed = press;
    isHeld = false;
    if (drawing) print = inked(drawing, press);
    if (prefersStillness()) gone = 1;
    paint();
    wake();
    done = window.setTimeout(() => onPress(press), prefersStillness() ? 0 : 420);
  }

  drawingOfStamp(chapter).then(
    (image) => {
      drawing = image;
    },
    () => {}, // They can press it all the same.
  );
  const sizes = new ResizeObserver(() => !isHeld && fit());
  sizes.observe(canvas);

  return {
    /** The wood follows the mouse. */
    follow(pointer: Pointer) {
      if (isHeld || pressed || prefersStillness()) return;
      [toX, toY] = under(pointer);
      wake();
    },
    hold(pointer: Pointer & { pointerType: string }) {
      if (pressed) return;
      [toX, toY] = under(pointer);
      // A finger is there at once.
      if (pointer.pointerType !== "mouse") [x, y] = [toX, toY];
      isHeld = true;
      held = 0;
      turn = (Math.random() - 0.5) * 0.3 + between(swing * 0.006, -0.16, 0.16);
      wake();
    },
    letGo() {
      if (!isHeld) return;
      [toX, toY] = [x, y];
      if (held > 0) return put(between(0.12 + held * 0.95, 0, 1), turn);
      // It never touched the paper.
      isHeld = false;
      wake();
    },
    /** Without pressing. */
    lift() {
      isHeld = false;
      held = 0;
      wake();
    },
    rest,
    pressOnce() {
      if (pressed || isHeld) return;
      [x, y] = [toX, toY] = [width * 0.5, height * 0.6];
      above = 0;
      put(EVEN.force, EVEN.angle);
    },
    stop() {
      isOver = true;
      cancelAnimationFrame(frame);
      clearTimeout(done);
      sizes.disconnect();
    },
  };
}
