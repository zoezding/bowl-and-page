import { prefersStillness } from "../stillness";

// Written again from TURN in design/canvas/Notes-Web. The book is one long strip of paper,
// folded in the middle of every page. Turning to another part folds the strip along, and
// the parts in between pass by. What turns is a copy. The real page shows once it stops.
// The whole site turns from tab to tab the same way: see LongSheet.tsx.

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

export const isTooSlow = () => isSlow;

/** Some parts beside each other, each folded in its middle, seen from the front. */
export interface Strip {
  element: HTMLElement;
  /** Looks at a part, counted from 0. In the middle between two of them, both stand half open. */
  draw: (position: number) => void;
  /** Puts something else in the place of a part. */
  replace: (index: number, part: Part) => void;
}

export interface Part extends Copy {
  /** As high as the strip. Otherwise it is as long as it has to be, like a page on a phone. */
  isCut: boolean;
}

/** Lays a strip of paper over the page. Whoever calls this says where, and takes it away again. */
export function layStrip(parts: Part[], width: number, height: number): Strip {
  const half = width / 2;
  const strip = document.createElement("div");
  strip.setAttribute("aria-hidden", "true");
  Object.assign(strip.style, {
    width: `${width}px`,
    height: `${height}px`,
    perspective: "2300px",
    perspectiveOrigin: "50% 42%",
    pointerEvents: "none",
  });

  const papers = ({ element, above, isCut }: Part) =>
    [0, 1].map((side) => {
      const paper = side ? (element.cloneNode(true) as HTMLElement) : element;
      Object.assign(paper.style, {
        position: "absolute",
        left: `${-side * half}px`,
        top: `${-above}px`,
        width: `${width}px`,
        maxWidth: "none",
        height: isCut ? `${height}px` : "auto",
        minHeight: `${height}px`,
        margin: "0",
      });
      return paper;
    });

  const folds = parts.map((part) =>
    papers(part).map((paper) => {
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
    }),
  );
  const count = parts.length;

  return {
    element: strip,
    replace: (index, part) =>
      papers(part).forEach((paper, side) => folds[index]![side]!.leaf.firstElementChild!.replaceWith(paper)),
    draw(position) {
      // Where each half begins, seen from above: x to the right, and z towards you.
      const x = [0];
      const z = [0];
      const angles: number[] = [];
      for (let index = 0; index < count; index++) {
        const open = 1 - Math.min(1, Math.abs(index - position));
        const flattest = index === 0 || index === count - 1 ? 0 : PASSING;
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
    },
  };
}

/** Turns a strip from one part to another. Gives back how to stop it. */
export function glide(strip: Strip, from: number, to: number, isLetGo: boolean, onEnd: () => void) {
  const way = Math.abs(to - from);
  const length = Math.max(200, isLetGo ? ONE_PART * way : ONE_PART + EACH_MORE * (way - 1));
  let frame = 0;
  let pictures = 0;
  let began: number | undefined;
  const draw = (now: number) => {
    began ??= now;
    pictures++;
    const time = Math.min(1, (now - began) / length);
    // A finger has set it in motion already.
    const eased = isLetGo ? 1 - (1 - time) ** 3 : time < 0.5 ? 4 * time ** 3 : 1 - (-2 * time + 2) ** 3 / 2;
    strip.draw(between(from, to, eased));
    if (time < 1) frame = requestAnimationFrame(draw);
    else {
      isSlow = (now - began) / pictures > TOO_SLOW;
      onEnd();
    }
  };
  frame = requestAnimationFrame(draw);
  return () => cancelAnimationFrame(frame);
}

/** In place of a turn, when the last one was too slow. Gives back how to stop it, or nothing when it can turn. */
export function slideInstead(page: Element, direction: number) {
  if (!isSlow) return undefined;
  const slide = page.animate(
    [{ transform: `translateX(${direction * 46}px)`, opacity: 0 }, { transform: "none", opacity: 1 }],
    { duration: 260, easing: "ease-out" },
  );
  return () => slide.cancel();
}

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
  const slide = slideInstead(page, Math.sign(to - from.part));
  if (slide) return slide;

  // A page on a phone is long. Only what is in the window has to turn.
  const height = Math.min(page.offsetHeight, innerHeight);
  const first = Math.min(from.part, to);
  const next = copyOf(page);
  // For what only stands up once the paper lies.
  next.element.dataset.next = "true";
  const isCut = matchMedia("(min-width: 981px)").matches;
  const parts = Array.from({ length: Math.abs(to - from.part) + 1 }, (_, index): Part => {
    const part = first + index;
    if (part === from.part) return { ...from.copy, isCut };
    return part === to ? { ...next, above: 0, isCut } : { element: passing(part), above: 0, isCut: true };
  });

  const strip = layStrip(parts, page.offsetWidth, height);
  Object.assign(strip.element.style, {
    position: "absolute",
    left: `${page.offsetLeft}px`,
    top: `${page.offsetTop}px`,
  });
  stage.append(strip.element);
  stage.dataset.turning = "true";
  const end = () => {
    strip.element.remove();
    delete stage.dataset.turning;
  };
  const stop = glide(strip, from.part - first, to - first, false, end);
  return () => {
    stop();
    end();
  };
}
