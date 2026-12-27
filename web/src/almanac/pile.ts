import { prefersStillness } from "../stillness";

// Written again from PILE in design/canvas/Notes-Web. The stickers on the cover fall, roll,
// and push each other away. You can pick one up and throw it, and a tap lifts one out, to its
// place beside the slip that says what it is. When nothing moves, it stops.

interface Sticker {
  element: HTMLElement;
  radius: number;
  x: number;
  y: number;
  speedX: number;
  speedY: number;
  angle: number;
  spin: number;
  /** How large it looks, next to its own size. */
  scale: number;
}

/** The sticker that was lifted out, and the box it goes to. */
interface Lifted {
  sticker: Sticker;
  slot: HTMLElement;
  /** Where the middle of that box is, and how wide it is. */
  x: number;
  y: number;
  width: number;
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
  private lifted: Lifted | null = null;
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
   * @param onPull - someone pulls the lifted sticker away.
   */
  constructor(
    private readonly room: HTMLElement,
    elements: HTMLElement[],
    private readonly edge: number,
    private readonly onTap: (element: HTMLElement) => void,
    private readonly onPull: () => void,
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
      scale: 1,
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
    if (!prefersStillness()) this.hello = window.setTimeout(this.sayHello, 500);
  }

  /** A small hop, once the paper lies. */
  private readonly sayHello = () => {
    if (this.room.closest('[data-turning="true"]')) this.hello = window.setTimeout(this.sayHello, 150);
    else this.hop(330);
  };

  stop() {
    this.end.abort();
    this.sizes.disconnect();
    clearTimeout(this.hello);
    cancelAnimationFrame(this.frame);
  }

  /** Lifts one out of the pile, to where the slot is. The one that was up there falls back. */
  lift(id?: string, slot?: HTMLElement | null) {
    const sticker = this.stickers.find(({ element }) => element.dataset.id === id);
    const former = this.lifted?.sticker;
    // It falls towards the middle, or it would stand on the one below.
    if (former && former !== sticker) former.speedX += former.x > this.width / 2 ? -320 : 320;
    this.lifted = sticker && slot ? { sticker, slot, x: 0, y: 0, width: 0 } : null;
    this.onTop(this.lifted?.sticker, "3");
    this.findSlot();
    if (prefersStillness()) this.settleDown();
    this.wake();
  }

  /** The slip lies at 2: over the pile, and under what is in the hand or lifted out. */
  private onTop(sticker: Sticker | undefined, height: string) {
    for (const { element } of this.stickers) element.style.zIndex = "";
    if (sticker) sticker.element.style.zIndex = height;
  }

  private findSlot() {
    const { lifted } = this;
    if (!lifted) return;
    const room = this.room.getBoundingClientRect();
    const { left, top, width, height } = lifted.slot.getBoundingClientRect();
    lifted.x = left + width / 2 - room.left;
    lifted.y = top + height / 2 - room.top;
    lifted.width = width;
  }

  /** On until everything lies still, without showing it. */
  private settleDown() {
    for (let step = 0; step < 900; step++) this.step();
    for (const sticker of this.stickers) sticker.speedX = sticker.speedY = sticker.spin = 0;
    this.draw();
  }

  /** The more stickers there are, the smaller they get. Then they lie down without a sound. */
  private settle() {
    const { clientWidth: width, clientHeight: height } = this.room;
    if (!width || (width === this.width && height === this.height)) return;
    this.width = width;
    this.height = height;

    // About half of the cover is for the pile, and the title keeps the rest.
    const count = this.stickers.length;
    const size = Math.max(36, Math.min(width * 0.235, 150, Math.sqrt((width * height * 0.56) / count)));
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
    this.findSlot();
    this.settleDown();
  }

  private step() {
    const { lifted } = this;
    for (const sticker of this.stickers) {
      const isHeld = sticker === this.held;
      const isLifted = sticker === lifted?.sticker && !isHeld;
      const size = isLifted ? lifted.width / (2 * sticker.radius) : 1;
      sticker.scale += (size - sticker.scale) * 0.07;
      if (isLifted) {
        // A long, soft spring takes it up to its place.
        sticker.speedX += ((lifted.x - sticker.x) * 130 - sticker.speedX * 19) * STEP;
        sticker.speedY += ((lifted.y - sticker.y) * 130 - sticker.speedY * 19) * STEP;
      } else if (isHeld) {
        // It follows the finger on a short spring.
        sticker.speedX = (this.pointer.x - this.grip.x - sticker.x) * 14;
        sticker.speedY = (this.pointer.y - this.grip.y - sticker.y) * 14;
      } else {
        sticker.speedY += GRAVITY * STEP;
      }
      const speed = Math.hypot(sticker.speedX, sticker.speedY);
      const most = isHeld || isLifted ? FASTEST_HELD : FASTEST;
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
    const { held } = this;
    // The one that was lifted out touches nothing.
    const stickers = this.stickers.filter((one) => one !== this.lifted?.sticker);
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
      if (sticker === this.lifted?.sticker) continue;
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
    for (const { element, radius, x, y, angle, scale } of this.stickers) {
      element.style.transform = `translate(${x - radius}px, ${y - radius}px) rotate(${angle}rad) scale(${scale})`;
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
    return this.stickers.findLast(
      (one) => Math.hypot(one.x - x, one.y - y) < one.radius * one.scale,
    );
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
    this.onTop(sticker, "3");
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
    } else {
      this.onTop(sticker, "1");
      if (sticker === this.lifted?.sticker) this.onPull();
    }
    this.wake();
  }
}
