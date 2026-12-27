import { drawingOf } from "../badges/drawings";
import { pictureOf } from "../pictures";
import { prefersStillness } from "../stillness";
import {
  boxAround,
  INK,
  lift,
  newCanvas,
  readBadge,
  trace,
  type Box,
  type Drawing,
  type Outline,
} from "./badge";

// Written again from ACT in design/canvas/Act. A badge acts out its own lesson, on a stage of
// 400 by 280, with pieces cut out of its own picture. A scene in `scenes/` says what stands
// there and what happens. This file has the pencils, the springs, and the hands.

const WIDTH = 400;
const HEIGHT = 280;
/** Where the badge was, and how large, when a piece stays in its place. */
const BADGE = { x: 74, y: 14, scale: 2.1 };
const FONT = '"Literata Variable", Georgia, serif';

const clamp = (value: number, low: number, high: number) => Math.min(high, Math.max(low, value));
const mix = (a: number, b: number, way: number) => a + (b - a) * way;
const ease = (way: number) => {
  const t = clamp(way, 0, 1);
  return t * t * (3 - 2 * t);
};
/** Chance that is the same every time. */
const seeded = (seed: number) => () => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};

type Shape = Path2D | ((path: Path2D) => void);

/** A number that swings to where it is sent. */
interface Spring {
  x: number;
  v: number;
  to: number;
  stiffness: number;
  damping: number;
  set(value: number): void;
}

/** A piece of the badge. */
interface Piece {
  outlines: Outline[];
  box: Box;
  /** More than 1 for a piece that is shown larger than the badge. */
  fine?: number;
  canvas?: HTMLCanvasElement;
  sharpness?: number;
}

interface Placing {
  /** Size, turn, and stretching. */
  s?: number;
  r?: number;
  sx?: number;
  sy?: number;
  /** The point that is put there, as a part of the width and the height. */
  ax?: number;
  ay?: number;
  opacity?: number;
}

/** Something a hand can pick up. */
interface Toy {
  x: number;
  y: number;
  /** How near a finger has to be. */
  r: number;
  /** Where it goes back to. */
  hx: number;
  hy: number;
  vx: number;
  vy: number;
  tx: number;
  ty: number;
  /** It has found its place. */
  on: boolean;
  /** 1 while it is in the hand. */
  grow: number;
  hide?: boolean;
  /** Where "Show me" sends it. */
  auto?: [number, number] | null;
  /** Says whether it stays where it was let go. */
  drop?: (toy: Toy) => boolean | undefined;
  tap?: (toy: Toy) => void;
  go(x: number, y: number): void;
  home(): void;
  fix(x?: number, y?: number): void;
}

/** What a scene gives back. */
export interface Scene {
  draw: (stage: Stage) => void;
  /** Moves things on. Says whether something still moves by itself. */
  tick?: (seconds: number, stage: Stage) => boolean;
  /** The next thing "Show me" does. Gives back how long to wait after it. */
  next?: () => number | undefined;
  tap?: (x: number, y: number, stage: Stage) => void;
  /** For a hand on the stage itself, away from any toy. */
  down?: (x: number, y: number, stage: Stage) => boolean;
  move?: (x: number, y: number, dx: number, dy: number, stage: Stage) => void;
  up?: (stage: Stage, moved: number) => void;
  over?: (toy: Toy, stage: Stage) => void;
  /** Where a hand can take hold. */
  hot?: (x: number, y: number, stage: Stage) => boolean;
  grip?: (x: number, y: number, stage: Stage) => boolean;
  /** Only moves sideways, so the page can still be scrolled up and down. */
  side?: boolean;
}

export type MakeScene = (stage: Stage, spoken: string[], written: string[]) => Scene;

export interface SceneFile {
  scene: MakeScene;
  /** The drawings it uses, by the name the scene gives them. Each is a file in `src/pictures/`. */
  foods: Record<string, string>;
}

export interface Telling {
  /** What the badge says now. */
  words?: string;
  /** What its button does. */
  button?: "Show me" | "Stop" | "Start over";
}

interface Options {
  canvas: HTMLCanvasElement;
  badge: string;
  file: SceneFile;
  spoken: string[];
  written: string[];
  /** How large the coloured badge was, for opening up from its circle. */
  round: number;
  tell: (telling: Telling) => void;
}

/** Slanted crayon strokes under an ink line, like the badges. */
function crayon(
  pen: CanvasRenderingContext2D,
  shape: Shape,
  colour: string,
  [left, top, right, bottom]: Box,
  { gap = 5.5, line = 2.6, lean = 0.62, wash = "80" } = {},
) {
  const path = shape instanceof Path2D ? shape : new Path2D();
  if (typeof shape === "function") shape(path);
  const height = bottom - top;
  pen.save();
  pen.fillStyle = "#fff";
  pen.fill(path);
  pen.clip(path);
  pen.fillStyle = colour + wash;
  pen.fillRect(left, top, right - left, height);
  pen.strokeStyle = colour;
  pen.lineWidth = gap * 0.4;
  pen.lineCap = "round";
  pen.beginPath();
  for (let x = left - height * lean; x < right; x += gap) {
    pen.moveTo(x, bottom);
    pen.lineTo(x + height * lean, top);
  }
  pen.stroke();
  pen.restore();
  if (!line) return;
  pen.strokeStyle = INK;
  pen.lineWidth = line;
  pen.lineJoin = pen.lineCap = "round";
  pen.stroke(path);
}

type CrayonOptions = NonNullable<Parameters<typeof crayon>[4]>;

export class Stage {
  readonly width = WIDTH;
  readonly height = HEIGHT;
  readonly INK = INK;
  readonly clamp = clamp;
  readonly mix = mix;
  readonly ease = ease;
  readonly seeded = seeded;
  readonly isStill = prefersStillness;
  readonly pen: CanvasRenderingContext2D;
  /** Seconds since the scene began. */
  time = 0;
  isOver = false;

  private readonly canvas: HTMLCanvasElement;
  private readonly options: Options;
  private readonly end = new AbortController();
  private readonly sizes: ResizeObserver;
  private badge?: Drawing;
  private foods = new Map<string, HTMLImageElement>();
  private ground?: HTMLCanvasElement;
  private scene?: Scene;
  private springs: Spring[] = [];
  private toys: Toy[] = [];
  private bits: { x: number; y: number; r: number; count: number; time: number }[] = [];
  private hand: {
    toy: Toy | null;
    isFree: boolean;
    x: number;
    y: number;
    dx: number;
    dy: number;
    moved: number;
  } | null = null;
  private scale = 1;
  private sharpness = 1;
  private frame = 0;
  private lastFrame = 0;
  private idleFor = 0;
  /** How far the stage has opened up from the circle of the badge. */
  private opened = 1;
  private isShowing = false;
  private timer = 0;
  private waiting?: () => void;
  /** What a scene wants to happen later, by its own clock. */
  private plans: { at: number; then: () => void }[] = [];
  private said = "";
  private isGone = false;

  constructor(options: Options) {
    this.options = options;
    this.canvas = options.canvas;
    this.pen = options.canvas.getContext("2d")!;
    const { signal } = this.end;
    const on = <Name extends keyof HTMLElementEventMap>(
      name: Name,
      listener: (event: HTMLElementEventMap[Name]) => void,
    ) => this.canvas.addEventListener(name, listener, { signal, passive: false });
    on("pointerdown", (event) => this.down(event));
    on("pointermove", (event) => this.move(event));
    on("pointerup", (event) => this.up(event));
    on("pointercancel", (event) => this.up(event));
    // A finger that starts on something it can move doesn't scroll the page.
    const hold = (event: TouchEvent) => {
      if (this.hand && (this.hand.toy || (this.hand.isFree && !this.scene?.side))) {
        event.preventDefault();
      }
    };
    on("touchstart", hold);
    on("touchmove", hold);
    this.sizes = new ResizeObserver(() => this.fit());
    this.sizes.observe(this.canvas);
    void this.load();
  }

  private async load() {
    const { badge, file } = this.options;
    const [drawing] = await Promise.all([
      readBadge(drawingOf(badge, "colour")!),
      ...Object.entries(file.foods).map(async ([name, picture]) => {
        const image = new Image();
        image.src = pictureOf(picture)!;
        await image.decode().catch(() => {});
        this.foods.set(name, image);
      }),
      document.fonts.load(`600 16px ${FONT}`).catch(() => {}),
    ]);
    if (this.isGone) return;
    this.badge = drawing;
    this.fit();
    this.waiting?.();
    this.waiting = undefined;
  }

  // What the page asks for

  /** The button under the stage. */
  press() {
    if (this.isOver) this.reset();
    else if (this.isShowing) this.stopShowing();
    else {
      this.whenReady(() => {
        if (prefersStillness()) return this.showEnd();
        this.isShowing = true;
        this.tellButton();
        this.showNext();
      });
    }
  }

  /** Right after the badge is coloured in: opens up from its circle, and then acts by itself. */
  play() {
    this.whenReady(() => {
      if (prefersStillness()) return this.showEnd();
      this.opened = 0;
      this.isShowing = true;
      this.timer = window.setTimeout(() => this.showNext(), 900);
      this.tellButton();
      this.wake();
    });
  }

  close() {
    this.isGone = true;
    this.end.abort();
    clearTimeout(this.timer);
    cancelAnimationFrame(this.frame);
    this.sizes.disconnect();
  }

  private whenReady(start: () => void) {
    if (this.scene) start();
    else this.waiting = start;
  }

  // What a scene uses

  say(words: string) {
    if (words === this.said) return;
    this.said = words;
    this.options.tell({ words });
  }

  /** The last words of the scene. */
  done(words: string) {
    this.say(words);
    if (!this.isOver) {
      this.isOver = true;
      this.stopShowing();
      this.tellButton();
    }
    this.wake();
  }

  later(then: () => void, milliseconds = 0) {
    this.plans.push({ at: this.time + milliseconds / 1000, then });
    this.wake();
  }

  get held() {
    return this.hand?.toy ?? null;
  }

  /** Where a point of the badge lies on the stage. */
  placeOf(x: number, y: number): [number, number] {
    return [BADGE.x + x * BADGE.scale, BADGE.y + y * BADGE.scale];
  }

  spring(x: number, stiffness = 120, damping = 14): Spring {
    const spring: Spring = {
      x,
      v: 0,
      to: x,
      stiffness,
      damping,
      set(value) {
        spring.x = spring.to = value;
        spring.v = 0;
      },
    };
    this.springs.push(spring);
    return spring;
  }

  part(...outlines: Outline[]): Piece {
    return { outlines, box: boxAround(outlines) };
  }

  /** Cuts a piece out of the badge, at the size it is shown now. */
  cut(piece: Piece) {
    const sharpness = this.scale * this.sharpness * BADGE.scale * (piece.fine ?? 1);
    if (piece.sharpness === sharpness) return piece;
    const [left, top, right, bottom] = piece.box;
    const canvas = newCanvas((right - left) * sharpness, (bottom - top) * sharpness);
    const pen = canvas.getContext("2d")!;
    pen.scale(sharpness, sharpness);
    pen.translate(-left, -top);
    for (const outline of piece.outlines) {
      pen.beginPath();
      trace(pen, outline);
      pen.fill();
    }
    pen.globalCompositeOperation = "source-in";
    pen.drawImage(lift(this.badge!, sharpness), -1, -1, 122, 122);
    piece.canvas = canvas;
    piece.sharpness = sharpness;
    return piece;
  }

  /** Puts a piece anywhere. `x` and `y` are where its middle goes. */
  put(piece: Piece, x: number, y: number, placing: Placing = {}) {
    this.cut(piece);
    const [left, top, right, bottom] = piece.box;
    const { s = BADGE.scale, r = 0, sx = 1, sy = 1, ax = 0.5, ay = 0.5, opacity = 1 } = placing;
    const width = (right - left) * s;
    const height = (bottom - top) * s;
    const { pen } = this;
    pen.save();
    pen.globalAlpha *= clamp(opacity, 0, 1);
    pen.translate(x, y);
    pen.rotate(r);
    pen.scale(sx, sy);
    pen.drawImage(piece.canvas!, -width * ax, -height * ay, width, height);
    pen.restore();
  }

  /** Leaves a piece where the badge had it, moved a little. */
  show(piece: Piece, placing: Placing & { dx?: number; dy?: number } = {}) {
    const [left, top, right, bottom] = piece.box;
    const { ax = 0.5, ay = 0.5, dx = 0, dy = 0 } = placing;
    const [x, y] = this.placeOf(mix(left, right, ax), mix(top, bottom, ay));
    this.put(piece, x + dx, y + dy, placing);
  }

  food(name: string, x: number, y: number, height: number, placing: Placing = {}) {
    const picture = this.foods.get(name);
    if (!picture?.width) return;
    const { r = 0, sx = 1, sy = 1, opacity = 1 } = placing;
    const width = (height * picture.width) / picture.height;
    const { pen } = this;
    pen.save();
    pen.globalAlpha *= clamp(opacity, 0, 1);
    pen.translate(x, y);
    pen.rotate(r);
    pen.scale(sx || 1, sy || 1);
    pen.drawImage(picture, -width / 2, -height / 2, width, height);
    pen.restore();
  }

  crayon(shape: Shape, colour: string, box: Box, options?: CrayonOptions) {
    crayon(this.pen, shape, colour, box, options);
  }

  disc(x: number, y: number, radius: number, colour: string, options?: CrayonOptions) {
    crayon(
      this.pen,
      (path) => path.arc(x, y, radius, 0, 7),
      colour,
      [x - radius, y - radius, x + radius, y + radius],
      { gap: Math.max(3, radius * 0.32), line: clamp(radius * 0.16, 1.6, 3), ...options },
    );
  }

  hexagon(x: number, y: number, radius: number, colour: string, turn = 0) {
    crayon(
      this.pen,
      (path) => {
        for (let i = 0; i < 6; i++) {
          const angle = turn + (i * Math.PI) / 3 + 0.5;
          path.lineTo(x + Math.cos(angle) * radius, y + Math.sin(angle) * radius);
        }
        path.closePath();
      },
      colour,
      [x - radius, y - radius, x + radius, y + radius],
      { gap: Math.max(3, radius * 0.42), line: clamp(radius * 0.2, 1.6, 3) },
    );
  }

  box(
    x: number,
    y: number,
    width: number,
    height: number,
    colour: string,
    options?: CrayonOptions & { round?: number },
  ) {
    const shape = (path: Path2D) => path.roundRect(x, y, width, height, options?.round ?? 3);
    crayon(this.pen, shape, colour, [x, y, x + width, y + height], options);
  }

  line(points: number[], width = 3, colour = INK, dash?: number[]) {
    const { pen } = this;
    pen.save();
    pen.strokeStyle = colour;
    pen.lineWidth = width;
    pen.lineCap = pen.lineJoin = "round";
    if (dash) pen.setLineDash(dash);
    pen.beginPath();
    for (let i = 0; i < points.length; i += 2) pen.lineTo(points[i]!, points[i + 1]!);
    pen.stroke();
    pen.restore();
  }

  text(
    words: string,
    x: number,
    y: number,
    size = 17,
    options: { opacity?: number; weight?: number; align?: CanvasTextAlign; colour?: string } = {},
  ) {
    const { pen } = this;
    pen.save();
    pen.globalAlpha *= clamp(options.opacity ?? 1, 0, 1);
    pen.font = `${options.weight ?? 600} ${size}px ${FONT}`;
    pen.textAlign = options.align ?? "center";
    pen.textBaseline = "middle";
    pen.fillStyle = options.colour ?? INK;
    pen.fillText(words, x, y);
    pen.restore();
  }

  /** A paper label. */
  label(
    words: string,
    x: number,
    y: number,
    options: { opacity?: number; size?: number; background?: string; colour?: string } = {},
  ) {
    const size = options.size ?? 15;
    const opacity = clamp(options.opacity ?? 1, 0, 1);
    if (opacity <= 0.01) return;
    const { pen } = this;
    pen.save();
    pen.globalAlpha *= opacity;
    pen.font = `600 ${size}px ${FONT}`;
    const width = pen.measureText(words).width + size * 1.1;
    const height = size * 1.75;
    pen.translate(clamp(x, width / 2 + 4, WIDTH - width / 2 - 4), y);
    pen.scale(mix(0.7, 1, opacity), mix(0.7, 1, opacity));
    pen.fillStyle = options.background ?? "#fffdf8";
    pen.strokeStyle = INK;
    pen.lineWidth = 2;
    pen.beginPath();
    pen.roundRect(-width / 2, -height / 2, width, height, 3);
    pen.fill();
    pen.stroke();
    pen.fillStyle = options.colour ?? INK;
    pen.textAlign = "center";
    pen.textBaseline = "middle";
    pen.fillText(words, 0, 1);
    pen.restore();
  }

  shadow(x: number, y: number, width: number) {
    const { pen } = this;
    pen.save();
    pen.fillStyle = "rgb(30 43 58 / 0.13)";
    pen.beginPath();
    pen.ellipse(x, y, Math.max(0, width), Math.max(2, width * 0.13), 0, 0, 7);
    pen.fill();
    pen.restore();
  }

  /** `more` can hold anything else the scene wants to know about it. */
  toy<More extends { x: number; y: number }>(more: More & Partial<Toy>): Toy & More {
    const toy = {
      r: 30,
      hx: more.x,
      hy: more.y,
      vx: 0,
      vy: 0,
      tx: more.x,
      ty: more.y,
      on: false,
      grow: 0,
      go: (x: number, y: number) => {
        toy.tx = x;
        toy.ty = y;
        this.wake();
      },
      home: () => toy.go(toy.hx, toy.hy),
      fix: (x?: number, y?: number) => {
        toy.on = true;
        if (x !== undefined && y !== undefined) toy.go(x, y);
      },
      ...more,
    } as Toy & More;
    this.toys.push(toy);
    return toy;
  }

  /** "Show me" moves a toy, slower than a hand. */
  fly(toy: Toy, x: number, y: number) {
    toy.auto = [x, y];
    toy.go(x, y);
    return 1000;
  }

  sparks(x: number, y: number, r = 26, count = 9) {
    if (!prefersStillness()) this.bits.push({ x, y, r, count, time: 0 });
  }

  wake() {
    if (this.frame || this.isGone || !this.scene) return;
    this.lastFrame = performance.now();
    this.frame = requestAnimationFrame(this.step);
  }

  // Showing it

  private tellButton() {
    this.options.tell({
      button: this.isOver ? "Start over" : this.isShowing ? "Stop" : "Show me",
    });
  }

  private stopShowing() {
    clearTimeout(this.timer);
    if (!this.isShowing) return;
    this.isShowing = false;
    this.tellButton();
  }

  private showNext() {
    if (this.isGone || !this.scene) return;
    const wait = this.isOver ? undefined : this.scene.next?.();
    this.wake();
    if (this.isOver || !this.scene.next) this.stopShowing();
    else this.timer = window.setTimeout(() => this.showNext(), wait || 900);
  }

  /** With motion turned off: everything happens, but only the last picture is drawn. */
  private showEnd() {
    let wait = 0;
    const second = 30;
    for (let step = 0; step < 120 * second && !this.isOver && this.scene?.next; step++) {
      if (wait <= 0) wait = (this.scene.next() || 900) / 1000;
      this.advance(1 / second);
      wait -= 1 / second;
    }
    for (let step = 0; step < 2 * second; step++) this.advance(1 / second);
    this.paint();
  }

  private reset() {
    this.stopShowing();
    this.isOver = false;
    this.springs = [];
    this.toys = [];
    this.bits = [];
    this.plans = [];
    this.time = 0;
    this.hand = null;
    const { file, spoken, written } = this.options;
    this.scene = undefined;
    this.scene = file.scene(this, spoken, written);
    this.tellButton();
    this.wake();
  }

  // Drawing

  private fit() {
    const width = this.canvas.clientWidth;
    if (!width || !this.badge) return;
    const sharpness = Math.min(2, devicePixelRatio || 1);
    if (this.ground && this.scale === width / WIDTH && this.sharpness === sharpness) return;
    this.scale = width / WIDTH;
    this.sharpness = sharpness;
    const zoom = this.scale * sharpness;
    this.canvas.width = Math.round(WIDTH * zoom);
    this.canvas.height = Math.round(HEIGHT * zoom);

    // The colour behind the badge, laid on with a broad pencil.
    this.ground = newCanvas(this.canvas.width, this.canvas.height);
    const pen = this.ground.getContext("2d")!;
    const chance = seeded(3);
    pen.scale(zoom, zoom);
    pen.fillStyle = "#fff";
    pen.fillRect(0, 0, WIDTH, HEIGHT);
    pen.globalAlpha = 0.3;
    pen.fillStyle = this.badge.backgroundColour;
    pen.fillRect(0, 0, WIDTH, HEIGHT);
    pen.globalAlpha = 0.62;
    pen.strokeStyle = this.badge.backgroundColour;
    pen.lineWidth = 4.6;
    pen.lineCap = "round";
    pen.beginPath();
    for (let x = -HEIGHT; x < WIDTH + HEIGHT; x += 13.5) {
      pen.moveTo(x + chance() * 5, HEIGHT + 9);
      pen.lineTo(x + HEIGHT * 0.62 + chance() * 5, -9);
    }
    pen.stroke();

    if (this.scene) this.paint();
    else this.reset();
  }

  private paint() {
    const { pen, scene } = this;
    const zoom = this.scale * this.sharpness;
    pen.setTransform(zoom, 0, 0, zoom, 0, 0);
    pen.clearRect(0, 0, WIDTH, HEIGHT);
    if (!scene) return;
    pen.save();
    if (this.opened < 1) {
      const from = this.options.round / 2 / this.scale;
      pen.beginPath();
      pen.arc(WIDTH / 2, HEIGHT / 2, mix(from, 260, ease(this.opened)), 0, 7);
      pen.clip();
    }
    pen.drawImage(this.ground!, 0, 0, WIDTH, HEIGHT);
    scene.draw(this);
    for (const { x, y, r, count, time } of this.bits) {
      const out = 1 - (1 - time) ** 3;
      pen.save();
      pen.globalAlpha = 1 - time ** 3;
      pen.strokeStyle = INK;
      pen.lineWidth = 2.6;
      pen.lineCap = "round";
      pen.beginPath();
      for (let i = 0; i < count; i++) {
        const angle = (i / count) * 2 * Math.PI + 0.3;
        const near = r * (0.75 + out * 0.5);
        const far = near + r * 0.4 * (1 - time * 0.6);
        pen.moveTo(x + Math.cos(angle) * near, y + Math.sin(angle) * near);
        pen.lineTo(x + Math.cos(angle) * far, y + Math.sin(angle) * far);
      }
      pen.stroke();
      pen.restore();
    }
    pen.restore();
  }

  private readonly step = (now: number) => {
    this.frame = 0;
    if (this.isGone || !this.scene) return;
    const seconds = clamp((now - this.lastFrame) / 1000, 0.001, 0.033);
    this.lastFrame = now;
    const isBusy = this.advance(seconds);
    this.paint();
    // It draws on for a moment, and then rests until something moves again.
    this.idleFor = isBusy ? 0 : this.idleFor + seconds;
    if (this.idleFor < 0.25) this.frame ||= requestAnimationFrame(this.step);
  };

  /** Moves everything on by a moment. Says whether something still moves. */
  private advance(seconds: number) {
    const isStill = prefersStillness();
    let isBusy =
      this.hand !== null || this.opened < 1 || this.bits.length > 0 || this.plans.length > 0;
    this.time += seconds;
    this.opened = Math.min(1, this.opened + seconds / 0.55);

    for (const spring of this.springs) if (moveSpring(spring, seconds, isStill)) isBusy = true;
    for (const toy of this.toys) if (this.moveToy(toy, seconds, isStill)) isBusy = true;
    this.bits = this.bits.filter((bit) => (bit.time += seconds / 0.6) < 1);
    if (this.scene?.tick?.(seconds, this)) isBusy = true;
    const due = this.plans.filter(({ at }) => at <= this.time);
    this.plans = this.plans.filter(({ at }) => at > this.time);
    for (const { then } of due) then();
    return isBusy;
  }

  private moveToy(toy: Toy, seconds: number, isStill: boolean) {
    const isHeld = this.hand?.toy === toy;
    toy.grow += ((isHeld ? 1 : 0) - toy.grow) * (1 - Math.exp(-seconds * 16));
    if (isHeld) return true;
    if (isStill) {
      toy.x = toy.tx;
      toy.y = toy.ty;
      toy.vx = toy.vy = 0;
    } else {
      const [stiffness, damping] = toy.auto ? [34, 11.5] : [150, 21];
      toy.vx += ((toy.tx - toy.x) * stiffness - toy.vx * damping) * seconds;
      toy.vy += ((toy.ty - toy.y) * stiffness - toy.vy * damping) * seconds;
      toy.x += toy.vx * seconds;
      toy.y += toy.vy * seconds;
    }
    if (toy.auto && Math.hypot(toy.auto[0] - toy.x, toy.auto[1] - toy.y) < 5) {
      toy.auto = null;
      this.land(toy);
      return true;
    }
    const isAway = Math.abs(toy.tx - toy.x) + Math.abs(toy.ty - toy.y) > 0.4;
    return isAway || Math.abs(toy.vx) + Math.abs(toy.vy) > 4 || toy.grow > 0.02;
  }

  private land(toy: Toy) {
    if (toy.drop?.(toy)) toy.on = true;
    else if (!toy.on) toy.home();
  }

  // Hands

  private placeUnder(event: PointerEvent): [number, number] {
    const box = this.canvas.getBoundingClientRect();
    const zoom = box.width / WIDTH || 1;
    return [(event.clientX - box.left) / zoom, (event.clientY - box.top) / zoom];
  }

  private toyAt(x: number, y: number) {
    return (
      this.toys.findLast(
        (toy) => !toy.on && !toy.hide && Math.hypot(x - toy.x, y - toy.y) < toy.r + 6,
      ) ?? null
    );
  }

  private down(event: PointerEvent) {
    const { scene } = this;
    if (event.button || !scene) return;
    const [x, y] = this.placeUnder(event);
    const toy = this.toyAt(x, y);
    // With a finger only near something, because elsewhere it scrolls the page.
    const near = scene.grip ?? scene.hot;
    const isAllowed = event.pointerType !== "touch" || !near || near(x, y, this);
    const isFree = !toy && isAllowed && Boolean(scene.down?.(x, y, this));
    if (!toy && !isFree && !scene.tap) return;
    this.stopShowing();
    this.hand = { toy, isFree, x, y, dx: toy ? toy.x - x : 0, dy: toy ? toy.y - y : 0, moved: 0 };
    if (toy) {
      toy.auto = null;
      // The one in the hand lies on top.
      this.toys = [...this.toys.filter((other) => other !== toy), toy];
    }
    if (toy || isFree) this.canvas.setPointerCapture(event.pointerId);
    this.wake();
  }

  private move(event: PointerEvent) {
    const { scene, hand } = this;
    const [x, y] = this.placeUnder(event);
    if (!hand) {
      const canHold = this.toyAt(x, y) || scene?.hot?.(x, y, this);
      this.canvas.style.cursor = canHold ? "grab" : scene?.tap ? "pointer" : "default";
      return;
    }
    const dx = x - hand.x;
    const dy = y - hand.y;
    hand.moved += Math.hypot(dx, dy);
    if (hand.toy) {
      const { toy } = hand;
      toy.x = toy.tx = clamp(x + hand.dx, 6, WIDTH - 6);
      toy.y = toy.ty = clamp(y + hand.dy, 6, HEIGHT - 6);
      toy.vx = toy.vy = 0;
      scene?.over?.(toy, this);
    } else if (hand.isFree) {
      scene?.move?.(x, y, dx, dy, this);
    }
    hand.x = x;
    hand.y = y;
    this.wake();
  }

  private up(event: PointerEvent) {
    const { scene, hand } = this;
    if (!hand) return;
    this.hand = null;
    const isCancelled = event.type === "pointercancel";
    if (hand.toy) {
      if (isCancelled) hand.toy.home();
      else if (hand.moved < 5 && hand.toy.tap) hand.toy.tap(hand.toy);
      else this.land(hand.toy);
    } else if (hand.isFree) {
      scene?.up?.(this, isCancelled ? 99 : hand.moved);
    } else if (hand.moved < 8 && !isCancelled) {
      scene?.tap?.(hand.x, hand.y, this);
    }
    this.wake();
  }
}

/** Says whether it still moves. */
function moveSpring(spring: Spring, seconds: number, isStill: boolean) {
  if (!isStill) {
    for (let half = 0; half < 2; half++) {
      const push = (spring.to - spring.x) * spring.stiffness - spring.v * spring.damping;
      spring.v += (push * seconds) / 2;
      spring.x += (spring.v * seconds) / 2;
    }
    const small = 0.001 * Math.max(1, Math.abs(spring.to));
    if (Math.abs(spring.v) > 2 * small || Math.abs(spring.to - spring.x) > small) return true;
  }
  spring.x = spring.to;
  spring.v = 0;
  return false;
}
