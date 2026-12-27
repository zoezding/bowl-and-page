import { prefersStillness } from "../stillness";

// Written again from PILE in design/canvas/Notes-Web. The stickers on the cover fall, roll,
// and push each other away. You can pick one up and throw it. When nothing moves, it stops.

interface Sticker {
  element: HTMLElement;
  radius: number;
  x: number;
  y: number;
  speedX: number;
  speedY: number;
  angle: number;
  spin: number;
}

const STEP = 1 / 120;
const GRAVITY = 2500;
/** Stickers that are wedged in can shiver for ever, so after this many frames they rest anyway. */
const LONGEST = 300;
const FASTEST = 1250;
const FASTEST_HELD = 4000;

const limit = (value: number, most: number) => Math.max(-most, Math.min(most, value));

export class Pile {
  private stickers: Sticker[];
  private width = 0;
  private height = 0;
  private frame = 0;
  private stillFor = 0;
  private awakeFor = 0;
  private held: Sticker | null = null;
  /** Where on the sticker the finger is. */
  private grip = { x: 0, y: 0 };
  private pointer = { x: 0, y: 0, time: 0 };
  private pressed = { x: 0, y: 0 };
  private readonly end = new AbortController();
  private readonly sizes: ResizeObserver;
  private hello = 0;

  /**
   * @param room - the cover, which holds the stickers.
   * @param edge - how far the pile stays from the sides and the bottom.
   */
  constructor(
    private readonly room: HTMLElement,
    elements: HTMLElement[],
    private readonly edge: number,
    private readonly onTap: (element: HTMLElement) => void,
  ) {
    this.stickers = elements.map((element) => ({
      element,
      radius: 0,
      x: 0,
      y: 0,
      speedX: 0,
      speedY: 0,
      angle: 0,
      spin: 0,
    }));

    const { signal } = this.end;
    room.addEventListener("pointerdown", (event) => this.pick(event), { signal });
    room.addEventListener("pointermove", (event) => this.brush(event), { signal });
    addEventListener("pointermove", (event) => this.drag(event), { signal });
    addEventListener("pointerup", () => this.letGo(true), { signal });
    addEventListener("pointercancel", () => this.letGo(false), { signal });

    // At once, so the first picture of the cover already has them in their places.
    this.settle();
    this.sizes = new ResizeObserver(() => this.settle());
    this.sizes.observe(room);
    if (!prefersStillness()) this.hello = window.setTimeout(() => this.hop(330), 500);
  }

  stop() {
    this.end.abort();
    this.sizes.disconnect();
    clearTimeout(this.hello);
    cancelAnimationFrame(this.frame);
  }

  /** The more stickers there are, the smaller they get. Then they lie down without a sound. */
  private settle() {
    const { clientWidth: width, clientHeight: height } = this.room;
    if (!width || (width === this.width && height === this.height)) return;
    this.width = width;
    this.height = height;

    // About half of the cover is for the pile, and the title keeps the rest.
    const count = this.stickers.length;
    const size = Math.max(36, Math.min(width * 0.235, 132, Math.sqrt((width * height * 0.56) / count)));
    this.stickers.forEach((sticker, index) => {
      sticker.radius = (size * (0.9 + (((index * 37) % 5) * 0.05))) / 2;
      sticker.element.style.width = sticker.element.style.height = `${sticker.radius * 2}px`;
    });

    const inRow = Math.max(3, Math.floor(width / (size * 1.03)));
    this.stickers.forEach((sticker, index) => {
      const row = Math.floor(index / inRow);
      sticker.x = (((index % inRow) + 0.5 + (row % 2) * 0.3) * width) / inRow;
      sticker.y = height - this.edge - (size / 2) * (1 + 1.8 * row);
      sticker.angle = 0;
    });
    for (let step = 0; step < 900; step++) this.step();
    for (const sticker of this.stickers) sticker.speedX = sticker.speedY = sticker.spin = 0;
    this.draw();
  }

  private step() {
    for (const sticker of this.stickers) {
      const isHeld = sticker === this.held;
      if (isHeld) {
        // It follows the finger on a short spring.
        sticker.speedX = (this.pointer.x - this.grip.x - sticker.x) * 14;
        sticker.speedY = (this.pointer.y - this.grip.y - sticker.y) * 14;
      } else {
        sticker.speedY += GRAVITY * STEP;
      }
      const speed = Math.hypot(sticker.speedX, sticker.speedY);
      const most = isHeld ? FASTEST_HELD : FASTEST;
      if (speed > most) {
        sticker.speedX *= most / speed;
        sticker.speedY *= most / speed;
      }
      sticker.x += sticker.speedX * STEP;
      sticker.y += sticker.speedY * STEP;
      // It rocks back until its picture stands upright.
      sticker.spin += (-Math.sin(sticker.angle) * 46 - sticker.spin * 2.6) * STEP;
      sticker.angle += sticker.spin * STEP;
    }
    for (let round = 0; round < 5; round++) {
      this.pushApart();
      this.keepInside();
    }
    for (const sticker of this.stickers) sticker.speedX *= 0.996;
  }

  private pushApart() {
    const { stickers, held } = this;
    for (let i = 0; i < stickers.length; i++) {
      for (let j = i + 1; j < stickers.length; j++) {
        const a = stickers[i]!;
        const b = stickers[j]!;
        const x = b.x - a.x;
        const y = b.y - a.y;
        const reach = (a.radius + b.radius) * 0.93;
        if (Math.abs(x) >= reach || Math.abs(y) >= reach) continue;
        const distance = Math.hypot(x, y) || 1;
        const overlap = reach - distance;
        if (overlap <= 0) continue;

        const towardsX = x / distance;
        const towardsY = y / distance;
        // A large one moves less, and the one in the hand not at all.
        const giveA = a === held ? 0 : b.radius ** 2;
        const giveB = b === held ? 0 : a.radius ** 2;
        const give = giveA + giveB || 1;
        a.x -= (towardsX * overlap * 0.8 * giveA) / give;
        a.y -= (towardsY * overlap * 0.8 * giveA) / give;
        b.x += (towardsX * overlap * 0.8 * giveB) / give;
        b.y += (towardsY * overlap * 0.8 * giveB) / give;

        const closing = (b.speedX - a.speedX) * towardsX + (b.speedY - a.speedY) * towardsY;
        if (closing < 0) {
          const push = closing * (closing < -120 ? 1.32 : 1);
          a.speedX += (towardsX * push * giveA) / give;
          a.speedY += (towardsY * push * giveA) / give;
          b.speedX -= (towardsX * push * giveB) / give;
          b.speedY -= (towardsY * push * giveB) / give;
        }
      }
    }
  }

  private keepInside() {
    for (const sticker of this.stickers) {
      const { radius } = sticker;
      const side = radius * 0.95 + this.edge * 0.4;
      const floor = this.height - this.edge - radius * 0.95;
      if (sticker.x < side) {
        sticker.x = side;
        if (sticker.speedX < 0) sticker.speedX *= -0.4;
      }
      if (sticker.x > this.width - side) {
        sticker.x = this.width - side;
        if (sticker.speedX > 0) sticker.speedX *= -0.4;
      }
      if (sticker.y > floor) {
        sticker.y = floor;
        if (sticker.speedY > 0) sticker.speedY = sticker.speedY > 130 ? sticker.speedY * -0.34 : 0;
        sticker.speedX *= 0.994;
        sticker.spin += (sticker.speedX / radius - sticker.spin) * 0.03;
      }
    }
  }

  private draw() {
    for (const { element, radius, x, y, angle } of this.stickers) {
      element.style.transform = `translate(${x - radius}px, ${y - radius}px) rotate(${angle}rad)`;
    }
  }

  private readonly tick = () => {
    this.frame = 0;
    this.step();
    this.step();
    this.draw();
    const liveliest = Math.max(
      ...this.stickers.map(
        ({ speedX, speedY, spin, angle }) =>
          Math.abs(speedX) + Math.abs(speedY) + Math.abs(spin) * 24 + Math.abs(Math.sin(angle)) * 60,
      ),
    );
    this.stillFor = liveliest < 26 && !this.held ? this.stillFor + 1 : 0;
    this.awakeFor++;
    if (this.stillFor < 24 && (this.held || this.awakeFor < LONGEST)) this.frame = requestAnimationFrame(this.tick);
  };

  private wake() {
    if (prefersStillness()) return;
    this.stillFor = 0;
    this.awakeFor = 0;
    this.frame ||= requestAnimationFrame(this.tick);
  }

  /** All of them jump a little. */
  private hop(power: number) {
    this.stickers.forEach((sticker, index) => {
      sticker.speedY = -(power + (((index * 137) % 7) * power) / 9);
      sticker.speedX = ((((index * 53) % 9) - 4) * power) / 9;
      sticker.spin = (((index * 31) % 5) - 2) * 1.6;
    });
    this.wake();
  }

  private placeOf(event: PointerEvent) {
    const box = this.room.getBoundingClientRect();
    return { x: event.clientX - box.left, y: event.clientY - box.top };
  }

  private under({ x, y }: { x: number; y: number }) {
    return this.stickers.findLast((one) => Math.hypot(one.x - x, one.y - y) < one.radius);
  }

  private pick(event: PointerEvent) {
    if (event.button) return;
    const place = this.placeOf(event);
    const sticker = this.under(place);
    this.pointer = { ...place, time: event.timeStamp };
    this.pressed = place;
    if (!sticker) return;
    this.held = sticker;
    this.grip = { x: place.x - sticker.x, y: place.y - sticker.y };
    // The one in the hand lies on top.
    for (const { element } of this.stickers) element.style.zIndex = "";
    sticker.element.style.zIndex = "1";
    this.wake();
  }

  private drag(event: PointerEvent) {
    if (!this.held) return;
    this.pointer = { ...this.placeOf(event), time: event.timeStamp };
    this.wake();
  }

  /** A mouse that passes over the pile stirs it. */
  private brush(event: PointerEvent) {
    if (this.held || event.pointerType !== "mouse") return;
    const place = this.placeOf(event);
    const seconds = Math.max(event.timeStamp - this.pointer.time, 8) / 1000;
    const speedX = limit((place.x - this.pointer.x) / seconds, 520);
    const speedY = limit((place.y - this.pointer.y) / seconds, 520);
    this.pointer = { ...place, time: event.timeStamp };
    if (prefersStillness()) return;
    const sticker = this.under(place);
    if (!sticker) return;
    sticker.speedX += (speedX - sticker.speedX) * 0.2;
    sticker.speedY += (speedY - sticker.speedY) * 0.2;
    sticker.spin += (speedX / 520) * 1.2;
    this.wake();
  }

  private letGo(isHere: boolean) {
    const sticker = this.held;
    if (!sticker) return;
    this.held = null;
    sticker.speedX = limit(sticker.speedX, 1700);
    sticker.speedY = limit(sticker.speedY, 1700);
    const { pointer, pressed } = this;
    if (isHere && Math.hypot(pointer.x - pressed.x, pointer.y - pressed.y) < 7) {
      sticker.speedY = -620;
      sticker.spin = 3;
      this.onTap(sticker.element);
    }
    this.wake();
  }
}
