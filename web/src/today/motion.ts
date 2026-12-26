export const prefersStillness = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

/** When each part of a new entry happens, in milliseconds after it is written. */
export function timingOf(words: string) {
  const count = words.trim().split(/\s+/).length;
  const step = Math.min(110, 1100 / count);
  const firstWord = 100;
  const pop = Math.round(firstWord + (count - 1) * step + 200);
  const fly = pop + 430;
  return { firstWord, step, pop, fly, land: fly + 700 };
}

/** A spring from 0 to 1. It goes a little past 1 and comes back. */
function spring(seconds: number, stiffness: number, damping: number) {
  const slow = damping / 2;
  const speed = Math.sqrt(stiffness - slow * slow);
  const swing = Math.cos(speed * seconds) + (slow / speed) * Math.sin(speed * seconds);
  return 1 - Math.exp(-slow * seconds) * swing;
}

interface Box {
  x: number;
  y: number;
  width: number;
}

/**
 * Pops the bird out of the sentence at `from`, then flies it to `to`.
 * Both are measured from the bird's own parent, so scrolling doesn't move them.
 * Before and after its flight, the style sheet hides it.
 */
export function flyBird(bird: HTMLElement, from: Box, to: Box, timing: ReturnType<typeof timingOf>) {
  const place = (x: number, y: number, width: number, turn: number) =>
    `translate(${x}px, ${y}px) rotate(${turn}deg) scale(${width / to.width})`;

  const length = timing.land - timing.pop;
  const frames: Keyframe[] = [];
  for (let time = 0; time < length; time += 16) {
    const flying = time - (timing.fly - timing.pop);
    if (flying < 0) {
      const size = Math.max(0, spring(time / 1000, 420, 16));
      const inset = (from.width * (1 - size)) / 2;
      frames.push({
        offset: time / length,
        visibility: "visible",
        transform: place(from.x + inset, from.y + inset, from.width * size, -40 * (1 - size)),
      });
    } else {
      const way = spring(flying / 1000, 170, 19);
      const between = (a: number, b: number) => a + (b - a) * way;
      frames.push({
        offset: time / length,
        visibility: "visible",
        transform: place(
          between(from.x, to.x),
          between(from.y, to.y),
          between(from.width, to.width),
          0,
        ),
      });
    }
  }
  // Without a frame at the very end, the browser would steer it back to where it isn't placed.
  frames.push({ offset: 1, visibility: "visible", transform: place(to.x, to.y, to.width, 0) });
  return bird.animate(frames, { duration: length, delay: timing.pop });
}
