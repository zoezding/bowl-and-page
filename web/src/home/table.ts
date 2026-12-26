import { foods, type FoodId } from "./foods";
import { calm, type Light } from "./light";
import type { Places } from "./places";

// The table of food, in depth. There is one camera: above the table, or in a chair. Where
// everything falls on the screen is worked out here, many times a second while something
// moves. So React draws the elements once, and this moves them.

export interface Parts {
  /** Two shadows, and its opening. */
  bowl: HTMLElement[];
  /** Its outside: the foot, the wall, a shade over the wall, and a line around it. */
  walls: SVGPathElement[];
  foods: HTMLElement[];
  shadows: HTMLElement[];
  cards: HTMLElement[];
}

interface Point {
  x: number;
  y: number;
}

/** A point on the screen, and how large things are there. */
interface Seen extends Point {
  scale: number;
}

interface View {
  angle: number;
  sin: number;
  cos: number;
  zoom: number;
  distance: number;
  /** The middle of the table on the screen, now and from above. */
  x: number;
  y: number;
  fromAboveY: number;
}

/** A value that swings to where it should be. */
interface Spring {
  at: number;
  speed: number;
}

interface Goal extends Point {
  size: number;
  turn: number;
  /** 0 is lying on the table, 1 is standing up like cardboard. */
  upright: number;
  /** How far above the table: in the bowl, it is as high as its opening. */
  up: number;
  isServed: boolean;
}

/** Where the small card of a food shows. */
interface Spot extends Seen {
  size: number;
  /** Something would hide its words, so it goes in front. */
  isInFront: boolean;
}

interface Piece {
  food: FoodId;
  height: number;
  goal: Goal;
  /** Foods leave one after another. Until then they stay with the goal before. */
  before: Goal;
  leavesAt: number;
  /** When it drops onto the table, as the page opens. */
  dropsAt: number;
  x: Spring;
  y: Spring;
  size: Spring;
  upright: Spring;
  up: Spring;
  wobble: Spring;
  lift: Spring;
  card: Spring;
  turn: number;
  opacity: number;
  /** Where someone put it, from above and from the chair. */
  putAt: [Point | null, Point | null];
  seen: Seen | null;
  spot: Spot | null;
  isHeld: boolean;
  isFalling: boolean;
}

type Box = [left: number, top: number, right: number, bottom: number];

const degree = Math.PI / 180;
const clamp = (value: number, least: number, most: number) =>
  Math.min(most, Math.max(least, value));
const ease = (t: number) => (t < 0.5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2);
const still = (at: number): Spring => ({ at, speed: 0 });

function pull(spring: Spring, to: number, stiffness: number, damping: number, seconds: number) {
  spring.speed += (stiffness * (to - spring.at) - damping * spring.speed) * seconds;
  spring.at += spring.speed * seconds;
}

/** How far a food hangs above the table when its `lift` is 1. */
const LIFT = 74;

/** How high the ring is that the bowl stands on. */
const FOOT = 24;

/** The outline of a round thing on the screen: the tightest line around all its points. */
function outline(points: Point[]) {
  const sorted = points.toSorted((a, b) => a.x - b.x || a.y - b.y);
  const half = (some: Point[]) => {
    const line: Point[] = [];
    for (const point of some) {
      while (line.length > 1) {
        const [a, b] = line.slice(-2) as [Point, Point];
        if ((b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x) > 0) break;
        line.pop();
      }
      line.push(point);
    }
    return line;
  };
  const all = [...half(sorted), ...half(sorted.toReversed())];
  return `M${all.map(({ x, y }) => `${x.toFixed(1)} ${y.toFixed(1)}`).join("L")}Z`;
}

const isOver = (a: Box, b: Box) => a[0] < b[2] && a[2] > b[0] && a[1] < b[3] && a[3] > b[1];

export class Table {
  private width = 0;
  private height = 0;
  /** How much smaller the page is shown, in a low window. The pointer counts in the window. */
  private fit = 1;
  private view!: View;
  private readonly pieces: Piece[];
  private served: FoodId | null = null;
  /** 0 is above the table, 1 is in the chair. */
  private lean = { at: 0, from: 0, to: 0 as 0 | 1, since: 0 };
  /** From the chair, the view follows the pointer a little. */
  private shift = { at: 0, to: 0 };
  private tip = { at: 0, to: 0 };
  /** The hour that the shadows show. When the page opens it runs up to the visitor's own. */
  private sun: { at: number; from: number; since: number };
  /** How far the deepest part of the bowl shows from the middle of its opening. */
  private bottom = 0;
  private hasBegun = false;
  private hasEnded = false;
  private frame = 0;
  private last = 0;
  private pointer = { x: 0, y: 0, time: 0 };
  private lastDrop = 0;

  constructor(
    private readonly host: HTMLElement,
    private readonly parts: Parts,
    private readonly places: Places,
    private readonly light: Light | null,
    private hour: number,
  ) {
    this.sun = { at: hour, from: hour, since: 0 };
    this.pieces = places.foods.map(({ food, width }) => {
      const goal: Goal = { x: 0, y: 0, size: 1, turn: 0, upright: 0, up: 0, isServed: false };
      return {
        food,
        height: width * foods[food].ratio,
        goal,
        before: goal,
        leavesAt: 0,
        dropsAt: 0,
        x: still(0),
        y: still(0),
        size: still(1),
        upright: still(0),
        up: still(0),
        wobble: still(0),
        lift: still(0),
        card: still(0),
        turn: 0,
        opacity: 1,
        putAt: [null, null],
        seen: null,
        spot: null,
        isHeld: false,
        isFalling: false,
      };
    });
    this.resize();
    light?.moveTo(hour);
  }

  end() {
    this.hasEnded = true;
    cancelAnimationFrame(this.frame);
    this.light?.end();
  }

  resize() {
    const { offsetWidth: width, offsetHeight: height } = this.host;
    this.fit = this.host.getBoundingClientRect().width / width || 1;
    if (!width || (width === this.width && height === this.height)) return;
    this.width = width;
    this.height = height;
    this.view = this.viewFrom(this.lean.at, 0);
    this.light?.resize(width, height);
    if (this.hasBegun) this.aim(this.lean.to === 1, this.served, true);
  }

  /** Sends everything to its place. */
  aim(isSeated: boolean, served: FoodId | null, atOnce = false) {
    const { places, lean } = this;
    const now = performance.now();
    const to = isSeated ? 1 : 0;
    const isFirst = !this.hasBegun;
    const isStill = calm() || atOnce;
    let isSittingDown = false;
    this.served = served;
    if (isFirst) {
      this.hasBegun = true;
      lean.at = lean.from = lean.to = to;
    } else if (lean.to !== to) {
      lean.from = lean.at;
      lean.to = to;
      lean.since = now;
      isSittingDown = true;
    }

    this.pieces.forEach((piece, i) => {
      const place = places.foods[i]!;
      const isServed = piece.food === served;
      const size = isServed
        ? places.served.width / place.width
        : isSeated
          ? place.seatedWidth / place.width
          : this.share;
      const inBowl = {
        x: 0,
        y: isSeated
          ? places.bowl.closer + places.served.fromChair
          : places.served.fromAbove + (piece.height * size) / 2,
      };
      const goal: Goal = {
        ...(isServed ? inBowl : this.homeOf(i, to)),
        size,
        turn: place.tilt * (isSeated ? 0.22 : isServed ? 0.6 : 1),
        upright: to,
        up: isServed ? places.bowl.height : 0,
        isServed,
      };
      piece.leavesAt = isSittingDown ? now + 90 + Math.abs(goal.x) * 0.55 + (i % 3) * 45 : 0;
      piece.before = isSittingDown ? piece.goal : goal;
      piece.goal = goal;
      if (!isFirst && !isStill) return;

      piece.x = still(goal.x);
      piece.y = still(goal.y);
      piece.size = still(goal.size);
      piece.upright = still(goal.upright);
      piece.up = still(goal.up);
      piece.wobble = still(0);
      piece.card = still(0);
      piece.turn = goal.turn;
      piece.leavesAt = 0;
      if (isFirst && !isStill) {
        piece.lift.at = 4.6;
        piece.opacity = 0;
        piece.dropsAt = now + 260 + i * 60;
      }
    });

    if (isStill) {
      lean.at = to;
      this.view = this.viewFrom(to, this.tip.at);
      this.draw();
    }
    this.wake();
  }

  /** Daylight runs from this hour to the visitor's own, once. */
  riseFrom(hour: number) {
    if (calm()) return;
    this.sun = { at: hour, from: hour, since: performance.now() };
    this.wake();
  }

  /** Time goes on while the page is open. */
  setHour(hour: number) {
    if (this.sun.since) return;
    this.hour = this.sun.at = hour;
    this.light?.moveTo(hour);
    this.wake();
  }

  /** Rocks a food a little, so people see that they can pick one. */
  nudge(food: FoodId) {
    const piece = this.pieces.find((piece) => piece.food === food);
    if (!piece || calm()) return;
    piece.wobble.speed += 1.5;
    this.wake();
  }

  /**
   * The pointer is a hand. The lamp follows it, the foods rock as it passes, and from the
   * chair the view shifts a little.
   */
  follow(event: PointerEvent) {
    const { width, height, pointer } = this;
    if (!width) return;
    const box = this.host.getBoundingClientRect();
    const x = (event.clientX - box.left) / this.fit;
    const y = (event.clientY - box.top) / this.fit;
    const spot = this.onTable(x, y);
    this.light?.follow(this.view.x + spot.x, this.view.fromAboveY + spot.y);

    const passed = event.timeStamp - pointer.time;
    if (passed > 0 && passed < 120) {
      const speed = ((x - pointer.x) / passed) * 1000;
      if (Math.abs(speed) > 140 && !this.pieces.some((piece) => piece.isHeld)) {
        this.brush(x, y, speed);
      }
    }
    this.pointer = { x, y, time: event.timeStamp };

    if (event.pointerType === "mouse" && !calm()) {
      this.shift.to = (x / width - 0.5) * 150;
      this.tip.to = (0.5 - y / height) * 3.5;
      if (this.lean.to) this.wake();
    }
  }

  /** Picks a food up until the pointer lets go. `serve` puts it in the bowl, or takes it out. */
  hold(event: PointerEvent, i: number, serve: () => void) {
    if (event.button) return;
    const piece = this.pieces[i]!;
    const element = this.parts.foods[i]!;
    const start = this.see(piece.x.at, piece.y.at, piece.up.at);
    let far = 0;
    let hasLooked = false;
    element.setPointerCapture(event.pointerId);
    element.style.cursor = "grabbing";
    piece.isHeld = true;
    piece.dropsAt = 0;
    piece.spot = null;
    this.wake();

    const move = (now: PointerEvent) => {
      const x = (now.clientX - event.clientX) / this.fit;
      const y = (now.clientY - event.clientY) / this.fit;
      far = Math.max(far, Math.hypot(x, y));
      const spot = this.onTable(start.x + x, start.y + y, piece.up.at);
      piece.x.at = spot.x;
      piece.y.at = spot.y;
      // Lifted with nothing in the bowl yet: a look at the card under it.
      if (!hasLooked && far > 60) {
        hasLooked = true;
        if (!this.served) piece.spot = this.spotFor(i);
      }
      piece.wobble.speed = clamp(piece.wobble.speed + now.movementX * 0.06, -3, 3);
      this.wake();
    };
    const letGo = () => {
      element.removeEventListener("pointermove", move);
      element.removeEventListener("pointerup", letGo);
      element.removeEventListener("pointercancel", letGo);
      element.style.cursor = "";
      piece.isHeld = false;
      piece.isFalling = far > 6;
      this.lastDrop = Date.now();
      const isInBowl = this.isOverBowl(piece);
      if (far < 6 || isInBowl !== (this.served === piece.food)) {
        serve();
      } else {
        if (!isInBowl) piece.putAt[this.lean.to] = { x: piece.x.at, y: piece.y.at };
        this.aim(this.lean.to === 1, this.served);
      }
    };
    element.addEventListener("pointermove", move);
    element.addEventListener("pointerup", letGo);
    element.addEventListener("pointercancel", letGo);
  }

  /** The browser also sends a click after a drag. `hold` has already dealt with that one. */
  get hasJustDropped() {
    return Date.now() - this.lastDrop < 300;
  }

  // ---- where things are

  /** How much of its width the table keeps on a narrow screen. */
  private get share() {
    return Math.min(1, this.width / this.places.screen.width);
  }

  private viewFrom(lean: number, tip: number): View {
    const { width, height } = this;
    const { screen, middle, chair } = this.places;
    const fit = Math.min(width / screen.width, height / screen.height);
    const angle = (chair.tip + tip) * lean * degree;
    return {
      angle,
      sin: Math.sin(angle),
      cos: Math.cos(angle),
      zoom: 1 + (chair.zoom * clamp(fit, chair.leastZoom, 1.18) - 1) * lean,
      distance: chair.distance,
      x: width / 2,
      y: (height * (middle.fromAbove + (middle.fromChair - middle.fromAbove) * lean)) / 100,
      fromAboveY: (height * middle.fromAbove) / 100,
    };
  }

  /** Where a point of the table falls on the screen. */
  private see(x: number, y: number, up = 0, view = this.view, shift = this.shift.at): Seen {
    const down = y * view.cos - up * view.sin;
    const near = y * view.sin + up * view.cos;
    const scale = view.zoom * (view.distance / (view.distance - near));
    return { x: view.x + view.zoom * shift + scale * (x - shift), y: view.y + scale * down, scale };
  }

  /** And back: which point of the table, or of a plane above it, is under this point of the screen. */
  private onTable(x: number, y: number, up = 0): Point {
    const { sin, cos, zoom, distance, ...view } = this.view;
    const shift = this.shift.at;
    const down = (y - view.y) / zoom;
    const tableY = (down * (distance - up * cos) + distance * up * sin) / (distance * cos + down * sin);
    const scale = distance / (distance - tableY * sin - up * cos);
    return { x: (x - view.x - zoom * shift) / (zoom * scale) + shift, y: tableY };
  }

  /** Would this food land in the bowl? Its wall counts too, because people aim at what they see. */
  private isOverBowl({ seen, upright, lift, height, size }: Piece) {
    if (!seen) return false;
    const { bowl } = this.places;
    const opening = this.see(0, bowl.closer * this.lean.at, bowl.height);
    // While you hold a food, its picture hangs a little above the point where it would land.
    const lying = ((1 - upright.at) * height * size.at) / 2;
    const middle = seen.y - (lying + lift.at * LIFT) * seen.scale;
    const across = (seen.x - opening.x) / (bowl.radius * opening.scale);
    const wall = middle > opening.y ? bowl.height * this.view.sin * 0.8 : 0;
    const down = (middle - opening.y) / ((bowl.radius * this.view.cos + wall) * opening.scale);
    return Math.hypot(across, down) < 1;
  }

  /** Where a food rests: from above (0), or from the chair (1). */
  private homeOf(i: number, lean: 0 | 1): Point {
    const piece = this.pieces[i]!;
    const place = this.places.foods[i]!;
    const putAt = piece.putAt[lean];
    if (putAt) return putAt;
    if (lean) {
      const wide = clamp(this.width / this.places.screen.width, 0.8, 1.35);
      return { x: place.seated[0] * wide, y: place.seated[1] };
    }
    const half = (piece.height * this.share) / 2;
    return {
      x: (place.above[0] - 0.5) * this.width - Math.sin(place.tilt * degree) * half,
      y:
        (place.above[1] - this.places.middle.fromAbove / 100) * this.height +
        Math.cos(place.tilt * degree) * half,
    };
  }

  /**
   * Room for a small card: close to where its food stood, never on the words in the middle,
   * and where as little as possible hides it.
   */
  private spotFor(i: number): Spot | null {
    const { width, height, places } = this;
    const lean = this.lean.to;
    const view = this.viewFrom(lean, 0);
    const see = (point: Point) => this.see(point.x, point.y, 0, view, 0);
    const home = this.homeOf(i, lean);
    const cardHeight = this.parts.cards[i]!.offsetHeight;
    const wanted = this.wantedSpot(i, home, cardHeight, lean, see);
    const wide = places.card.width * wanted.size;
    const tall = cardHeight * wanted.size;
    const [side, up, down] = places.card.keepOut;
    const words: Box = [width / 2 - side, view.y - up, width / 2 + side, view.y + down];

    const inFront = this.pieces.flatMap((piece, j): Box[] => {
      const { goal } = piece;
      if (!lean || j === i || goal.y <= home.y) return [];
      const seen = see(goal);
      const size = goal.size * seen.scale;
      const half = (places.foods[j]!.width * size) / 2 - 8;
      return [[seen.x - half, seen.y - piece.height * size + 10, seen.x + half, seen.y]];
    });

    let best: (Spot & { cost: number }) | null = null;
    for (const across of [0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]) {
      for (const along of [0, -26, 26, -52, 52, -84, 84, 120]) {
        const x = clamp(wanted.x + across * wide, 12 + wide / 2, width - 12 - wide / 2);
        const y = clamp(wanted.y + along, 64 + tall, height - 66);
        const box: Box = [x - wide / 2 - 7, y - tall - 12, x + wide / 2 + 7, y + 7];
        if (lean && isOver(box, words)) continue;
        const hidden = inFront
          .filter((other) => isOver(box, other))
          .reduce(
            (sum, other) =>
              sum +
              (Math.min(box[2], other[2]) - Math.max(box[0], other[0])) *
                (Math.min(box[3], other[3]) - Math.max(box[1], other[1])),
            0,
          );
        const cost = Math.abs(x - wanted.x) + Math.abs(y - wanted.y) * 1.2 + hidden * 0.03;
        if (best && cost >= best.cost) continue;
        best = { x, y, size: wanted.size, scale: wanted.scale, isInFront: hidden > 60, cost };
      }
    }
    return best;
  }

  /** Where the food stood, or further back when something in front would hide the words. */
  private wantedSpot(
    i: number,
    home: Point,
    cardHeight: number,
    lean: 0 | 1,
    see: (point: Point) => Seen,
  ) {
    const { card, foods: all } = this.places;
    if (!lean) {
      const half = (this.pieces[i]!.height * this.share) / 2;
      const under = see({
        x: home.x + Math.sin(all[i]!.tilt * degree) * half,
        y: home.y - half + cardHeight / 2,
      });
      return { x: under.x, y: under.y, size: 1, scale: 1 };
    }
    const at = see(home);
    const size = clamp(at.scale * 0.92, 0.88, card.largest);
    const half = (card.width / 2) * size;
    const x = clamp(at.x, 14 + half, this.width - 14 - half);
    let y = at.y;
    this.pieces.forEach((piece, j) => {
      const other = this.homeOf(j, 1);
      if (j === i || other.y <= home.y) return;
      const seen = see(other);
      const { seatedWidth, width } = all[j]!;
      if (Math.abs(seen.x - x) < (seatedWidth * seen.scale) / 2 + half - 12) {
        y = Math.min(y, seen.y - (seatedWidth / width) * piece.height * seen.scale * 0.94);
      }
    });
    const zoom = this.viewFrom(1, 0).zoom;
    return { x, y: Math.max(y, at.y - 190), size, scale: at.scale / zoom };
  }

  // ---- movement

  private brush(x: number, y: number, speed: number) {
    if (calm()) return;
    this.pieces.forEach((piece) => {
      const { seen } = piece;
      if (!seen || piece.isHeld) return;
      const middle = seen.y - piece.height * piece.size.at * seen.scale * 0.5;
      const near = 1 - Math.hypot(x - seen.x, y - middle) / 168;
      if (near > 0) piece.wobble.speed += clamp(speed, -2600, 2600) * 0.0011 * near;
    });
    this.wake();
  }

  /** Something landed, so what stands next to it wobbles. */
  private thump(landed: Piece, hard: number) {
    if (calm()) return;
    for (const piece of this.pieces) {
      const away = Math.hypot(piece.x.at - landed.x.at, piece.y.at - landed.y.at);
      if (piece === landed || away >= 330) continue;
      const side = piece.x.at < landed.x.at ? -1 : 1;
      piece.wobble.speed += side * hard * 1.5 * (1 - away / 330);
    }
  }

  private wake() {
    if (this.frame || this.hasEnded) return;
    this.last = performance.now();
    this.frame = requestAnimationFrame(this.tick);
  }

  /** One picture. It asks for the next only while something still moves. */
  private readonly tick = (now: number) => {
    this.frame = 0;
    const { lean, shift, tip, sun } = this;
    const seconds = clamp((now - this.last) / 1000, 0, 0.12);
    this.last = now;
    let isMoving = false;

    if (lean.at !== lean.to) {
      const done = clamp((now - lean.since) / this.places.chair.time, 0, 1);
      lean.at = done === 1 ? lean.to : lean.from + (lean.to - lean.from) * ease(done);
      isMoving = true;
    }
    const step = 1 - Math.exp(-seconds * 6);
    const shiftLeft = shift.to * lean.to - shift.at;
    const tipLeft = tip.to * lean.to - tip.at;
    shift.at += shiftLeft * step;
    tip.at += tipLeft * step;
    if (Math.abs(shiftLeft) > 0.3 || Math.abs(tipLeft) > 0.02) isMoving = true;

    if (sun.since) {
      const done = clamp((now - sun.since) / 2600, 0, 1);
      sun.at = sun.from + (this.hour - sun.from) * (1 - (1 - done) ** 3);
      if (done === 1) sun.since = 0;
      this.light?.jumpTo(sun.at);
      isMoving = true;
    }

    this.view = this.viewFrom(lean.at, tip.at);
    for (const piece of this.pieces) {
      if (this.movePiece(piece, now, seconds)) isMoving = true;
    }
    this.draw();
    if (isMoving) this.frame = requestAnimationFrame(this.tick);
  };

  /** Says whether it still moves. */
  private movePiece(piece: Piece, now: number, seconds: number) {
    if (now < piece.dropsAt) return true;
    piece.dropsAt = 0;
    const isWaiting = now < piece.leavesAt;
    const goal = isWaiting ? piece.before : piece.goal;
    const cardGoal = piece.spot && piece.isHeld && this.lean.at === this.lean.to ? 1 : 0;
    const { x, y, size, upright, up, wobble, lift, card } = piece;

    // Springs need small steps.
    const steps = Math.max(1, Math.ceil(seconds / 0.012));
    for (let n = 0; n < steps; n++) {
      const dt = seconds / steps;
      if (!piece.isHeld) {
        pull(x, goal.x, 95, 17, dt);
        pull(y, goal.y, 95, 17, dt);
      }
      pull(size, goal.size, 120, 18, dt);
      pull(upright, goal.upright, 150, 13, dt);
      pull(up, goal.up, 95, 17, dt);
      pull(wobble, 0, 120, 5.2, dt);
      pull(card, cardGoal, 170, 17, dt);
      pull(lift, piece.isHeld ? 0.55 : 0, 150, 17, dt);
      if (lift.at < 0) {
        if (piece.isFalling) this.thump(piece, 0.8);
        else if (lift.speed < -3) this.thump(piece, 0.35);
        piece.isFalling = false;
        lift.at = lift.speed = 0;
      }
    }
    piece.turn += (goal.turn - piece.turn) * (1 - Math.exp(-seconds * 7));
    piece.opacity += (1 - piece.opacity) * (1 - Math.exp(-seconds * 12));
    wobble.at = clamp(wobble.at, -0.32, 0.32);

    return (
      isWaiting ||
      Math.abs(goal.x - x.at) + Math.abs(goal.y - y.at) + Math.abs(goal.up - up.at) > 0.4 ||
      Math.abs(x.speed) + Math.abs(y.speed) > 3 ||
      Math.abs(goal.size - size.at) > 0.002 ||
      Math.abs(goal.upright - upright.at) + Math.abs(upright.speed) * 0.1 > 0.002 ||
      Math.abs(wobble.at) + Math.abs(wobble.speed) * 0.1 > 0.0015 ||
      (!piece.isHeld && lift.at + Math.abs(lift.speed) * 0.1 > 0.003) ||
      Math.abs(goal.turn - piece.turn) > 0.05 ||
      piece.opacity < 0.99 ||
      Math.abs(card.at - cardGoal) > 0.003
    );
  }

  // ---- drawing

  private draw() {
    const { view } = this;
    this.drawBowl();
    this.light?.lieOn(
      [view.sin, view.cos, view.zoom, view.distance],
      [view.x, view.y, view.fromAboveY, this.shift.at],
    );
    this.pieces.forEach((piece, i) => {
      this.drawFood(piece, i);
      this.drawCard(piece, i);
    });
  }

  /** Where the sun is: from -0.5 in the morning to 0.5 in the evening, and how low. */
  private get sunlight() {
    const hour = this.sun.at;
    if (hour <= 6 || hour >= 19) return null;
    const across = (hour - 6) / 13;
    return { side: across - 0.5, low: 1 - Math.sin(Math.PI * across) };
  }

  private drawBowl() {
    const [far, near, opening] = this.parts.bowl as [HTMLElement, HTMLElement, HTMLElement];
    const { view, sunlight } = this;
    const { radius, foot, height, closer } = this.places.bowl;
    const shift = this.shift.at;
    const lean = this.lean.at;
    const camera =
      `translate(${view.zoom * shift}px, ${view.y - view.fromAboveY}px) scale(${view.zoom}) ` +
      `perspective(${view.distance}px) rotateX(${view.angle}rad)`;
    const at = (up: number) => `${camera} translate3d(${-shift}px, ${closer * lean}px, ${up}px)`;

    // The wall throws a wide, soft shadow, and the foot a small, dark one.
    const x = sunlight ? sunlight.side * 90 : 0;
    const y = sunlight ? 14 + 26 * sunlight.low : 16;
    far.style.transform = `${at(0)} translate(${x}px, ${y}px) scale(0.94)`;
    near.style.transform = `${at(0)} translate(${x * 0.2}px, ${y * 0.3}px) scale(${(foot * 1.16) / radius})`;
    far.style.opacity = sunlight ? "0.2" : "0.28";
    near.style.opacity = "0.34";

    opening.style.transform = at(height);
    // From the chair you look at the far side of the inside, and its bottom is nearer to you.
    // In steps, because each new number paints it again.
    const bottom = Math.round((height * 0.86 * view.sin) / view.cos / 4) * 4;
    if (bottom !== this.bottom) {
      this.bottom = bottom;
      opening.style.setProperty("--bottom", `${bottom}px`);
    }

    const ring = (r: number, up: number) =>
      Array.from({ length: 40 }, (_, i): Point => {
        const turn = (i / 20) * Math.PI;
        return this.see(Math.cos(turn) * r, closer * lean + Math.sin(turn) * r, up);
      });
    const ringAt = (part: number) => {
      const wide = 1 - (1 - part) ** 1.75;
      return ring(foot + (radius - foot) * wide ** 0.8, FOOT + (height - FOOT) * part);
    };
    const wall = outline([0, 0.03, 0.08, 0.16, 0.26, 0.38, 0.52, 0.68, 0.84, 1].flatMap(ringAt));
    const [under, side, shade, line] = this.parts.walls;
    under!.setAttribute("d", outline([...ring(foot * 1.05, 0), ...ring(foot, FOOT)]));
    side!.setAttribute("d", wall);
    shade!.setAttribute("d", wall);
    // Only the half towards you: the rest is behind the bowl.
    line!.setAttribute("d", `M${ringAt(0.66).slice(0, 21).map(({ x, y }) => `${x} ${y}`).join("L")}`);
  }

  private drawFood(piece: Piece, i: number) {
    const { view, sunlight } = this;
    const { goal } = piece;
    const food = this.parts.foods[i]!;
    const shadow = this.parts.shadows[i]!;
    const lean = this.lean.at;
    const lift = piece.lift.at;
    const upright = piece.upright.at;
    const seen = this.see(piece.x.at, piece.y.at, piece.up.at);
    const scale = seen.scale * piece.size.at;
    const turn = `rotate(${piece.turn}deg)`;
    const wobble = `rotate(${piece.wobble.at}rad)`;
    piece.seen = seen;

    const leanBack = view.angle / degree - upright * (view.angle / degree + 7 * lean);
    food.style.transform =
      `translate(${seen.x}px, ${seen.y - lift * LIFT * seen.scale}px) scale(${scale * (1 + lift * 0.07)}) ` +
      `${wobble} perspective(900px) rotateX(${leanBack}deg) ${turn}`;
    food.style.opacity = `${piece.opacity}`;
    const layer = piece.y.at / 4 + (upright < 0.5 ? (i % 3) + (goal.isServed ? 200 : 0) : 0);
    food.style.zIndex = piece.isHeld ? "900" : `${300 + Math.round(layer)}`;

    // By day every shadow falls the same way. At night each one falls away from the lamp.
    const across = seen.x / this.width - 0.5;
    const along = seen.y / this.height;
    const fallX = sunlight ? sunlight.side * 1.25 : clamp(across * 1.6, -0.9, 0.9);
    const fallY = sunlight ? 0.55 + 0.45 * sunlight.low : clamp((along - 0.4) * 1.7, -0.7, 0.8);
    const besideX = (sunlight ? sunlight.side : across) * 34;
    const besideY = sunlight ? 7 + 9 * sunlight.low : (along - 0.42) * 26 + 5;
    const beside = (goal.isServed ? 0.5 : 1) * (1 - upright) * (1 + lift * 2.4);
    const x = besideX * beside + fallX * lift * 60 * upright;
    const y = besideY * beside + fallY * lift * 40 * upright;
    const stands = Math.sin(upright * 82 * degree);
    let flat = Math.cos(upright * 82 * degree) - fallY * stands;
    flat = scale * view.cos * flat + (Math.abs(flat) < 0.02 ? 0.02 : 0);
    shadow.style.transform =
      `translate(${seen.x + x}px, ${seen.y + y - upright * piece.height * scale * 0.085}px) ` +
      `matrix(${scale}, 0, ${-scale * stands * fallX}, ${flat}, 0, 0) ${wobble} ${turn}`;
    const dark = (sunlight ? 0.3 : 0.42) * (1 - Math.min(0.7, lift * 0.3));
    shadow.style.opacity = `${dark * piece.opacity}`;
  }

  private drawCard(piece: Piece, i: number) {
    const card = this.parts.cards[i]!;
    const { spot } = piece;
    const shown = piece.card.at;
    const isShown = spot && shown > 0.02;
    card.style.visibility = isShown ? "visible" : "hidden";
    if (!isShown) return;
    const isSeated = this.lean.to === 1;
    const { view } = this;
    const x = spot.x + (isSeated ? view.zoom * this.shift.at * (1 - spot.scale) : 0);
    const back = (1 - shown) * (view.angle / degree + (isSeated ? 60 : 0));
    card.style.transform =
      `translate(${x}px, ${spot.y}px) translate(-50%, -100%) scale(${spot.size}) ` +
      `perspective(700px) rotateX(${back}deg) rotate(${i % 2 ? 1.6 : -1.8}deg)`;
    card.style.opacity = `${clamp(shown * 1.6, 0, 1)}`;
    const layer = isSeated ? 304 + Math.round(this.homeOf(i, 1).y / 4) : 1;
    card.style.zIndex = `${spot.isInFront ? 850 : layer}`;
  }
}
