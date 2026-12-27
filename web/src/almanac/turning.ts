import { prefersStillness } from "../stillness";

// Written again from TURN in design/canvas/Notes-Web. The book is one long strip of paper,
// folded in the middle of every page. Turning to another part folds the strip along, and
// the parts in between pass by. What turns is a copy. The real page shows once it stops.

/** A copy of a page, and where it was. */
export interface Copy {
  element: HTMLElement;
  /** How far it was scrolled up. */
  above: number;
}

export function copyOf(page: HTMLElement): Copy {
  const element = page.cloneNode(true) as HTMLElement;
  element.setAttribute("aria-hidden", "true");
  // A canvas is copied without its picture.
  const canvases = page.querySelectorAll("canvas");
  element.querySelectorAll("canvas").forEach((copy, index) => {
    const original = canvases[index]!;
    if (original.width && original.height) copy.getContext("2d")?.drawImage(original, 0, 0);
  });
  const { top, height } = page.getBoundingClientRect();
  return { element, above: Math.max(0, Math.min(-top, height - innerHeight)) };
}

const ONE_PART = 640;
const EACH_MORE = 130;
/** How far a fold stands open while it passes, and at the ends, in degrees. */
const CLOSED = 72;
const PASSING = 36;

const between = (a: number, b: number, way: number) => a + (b - a) * way;
const inRadians = (degrees: number) => (degrees * Math.PI) / 180;

/** Once a turn was slower than 25 pictures a second, the next ones are only a slide. */
let isSlow = false;
const TOO_SLOW = 40;

interface Turn {
  /** What holds the page. The strip is laid over it. */
  stage: HTMLElement;
  page: HTMLElement;
  from: { part: number; copy: Copy };
  to: number;
  /** Draws a part that only passes by. */
  passing: (part: number) => HTMLElement;
}

/** Turns the paper from one part of the book to another. Gives back how to stop it. */
export function turnPaper({ stage, page, from, to, passing }: Turn): () => void {
  if (prefersStillness()) return () => {};
  const direction = Math.sign(to - from.part);
  if (isSlow) {
    const slide = page.animate(
      [{ transform: `translateX(${direction * 46}px)`, opacity: 0 }, { transform: "none", opacity: 1 }],
      { duration: 260, easing: "ease-out" },
    );
    return () => slide.cancel();
  }

  const width = page.offsetWidth;
  // A page on a phone is long. Only what is in the window has to turn.
  const height = Math.min(page.offsetHeight, innerHeight);
  const half = width / 2;
  const first = Math.min(from.part, to);
  const count = Math.abs(to - from.part) + 1;

  const strip = document.createElement("div");
  strip.setAttribute("aria-hidden", "true");
  Object.assign(strip.style, {
    position: "absolute",
    left: `${page.offsetLeft}px`,
    top: `${page.offsetTop}px`,
    width: `${width}px`,
    height: `${height}px`,
    perspective: "2300px",
    perspectiveOrigin: "50% 42%",
    pointerEvents: "none",
  });

  const next = copyOf(page);
  // For what only stands up once the paper lies.
  next.element.dataset.next = "true";
  const folds = Array.from({ length: count }, (_, index) => {
    const part = first + index;
    const { element, above } =
      part === from.part
        ? from.copy
        : part === to
          ? { ...next, above: 0 }
          : { element: passing(part), above: 0 };
    return [0, 1].map((side) => {
      const paper = side ? (element.cloneNode(true) as HTMLElement) : element;
      Object.assign(paper.style, {
        position: "absolute",
        left: `${-side * half}px`,
        top: `${-above}px`,
        width: `${width}px`,
        maxWidth: "none",
        height: part === from.part || part === to ? "auto" : `${height}px`,
        minHeight: `${height}px`,
        margin: "0",
      });
      if (matchMedia("(min-width: 981px)").matches) paper.style.height = `${height}px`;
      const shade = document.createElement("div");
      Object.assign(shade.style, { position: "absolute", inset: "0", background: "#262421" });
      const leaf = document.createElement("div");
      Object.assign(leaf.style, {
        position: "absolute",
        left: "0",
        top: "0",
        // A little wider, so no line shows between the two halves.
        width: `${half + 0.6}px`,
        height: "100%",
        overflow: "hidden",
        transformOrigin: "0 0",
        willChange: "transform",
      });
      leaf.append(paper, shade);
      strip.append(leaf);
      return { leaf, shade };
    });
  });
  stage.append(strip);
  stage.dataset.turning = "true";

  const start = from.part - first;
  const goal = to - first;
  const length = ONE_PART + EACH_MORE * (count - 2);
  let frame = 0;
  let pictures = 0;
  let began: number | undefined;

  const stop = () => {
    cancelAnimationFrame(frame);
    strip.remove();
    delete stage.dataset.turning;
  };

  const draw = (now: number) => {
    began ??= now;
    pictures++;
    const time = Math.min(1, (now - began) / length);
    const way = time < 0.5 ? 4 * time ** 3 : 1 - (-2 * time + 2) ** 3 / 2;
    const position = between(start, goal, way);

    // Where each half begins, seen from above: x to the right, and z towards you.
    const x = [0];
    const z = [0];
    const angles: number[] = [];
    for (let index = 0; index < count; index++) {
      const open = 1 - Math.min(1, Math.abs(index - position));
      const flattest = index === start || index === goal ? 0 : PASSING;
      const angle = inRadians(between(CLOSED, flattest, open * open * (3 - 2 * open)));
      angles.push(angle);
      for (const side of [-1, 1]) {
        x.push(x.at(-1)! + half * Math.cos(angle));
        z.push(z.at(-1)! + side * half * Math.sin(angle));
      }
    }
    const left = Math.min(Math.floor(position), count - 1);
    const right = Math.min(left + 1, count - 1);
    const middle = between(x[2 * left + 1]!, x[2 * right + 1]!, position - left);

    folds.forEach((halves, index) =>
      halves.forEach(({ leaf, shade }, side) => {
        const isFar = Math.abs(index - position) > 1.7;
        leaf.style.display = isFar ? "none" : "";
        if (isFar) return;
        const angle = angles[index]!;
        const corner = 2 * index + side;
        leaf.style.transform =
          `translate3d(${x[corner]! - middle + half}px, 0, ${z[corner]!}px) ` +
          `rotateY(${side ? -angle : angle}rad)`;
        // The side that turns away from the window is darker.
        shade.style.opacity = String(Math.min(0.42, Math.sin(angle) * (side ? 0.16 : 0.4)));
      }),
    );

    if (time < 1) frame = requestAnimationFrame(draw);
    else {
      isSlow = (now - began) / pictures > TOO_SLOW;
      stop();
    }
  };
  frame = requestAnimationFrame(draw);
  return stop;
}
