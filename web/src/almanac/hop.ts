import { prefersStillness } from "../stillness";

/** The words come in first, and the table is still moving. */
const WAIT = 750;

/** Lifts the bowl off the table and drops it where the last full stop goes. Gives back how to stop it. */
export function hop(bowl: HTMLElement, place: HTMLElement, onLanding: () => void): () => void {
  let stop = () => {};
  const land = () => (prefersStillness() ? onLanding() : (stop = fly(bowl, place, onLanding)));
  const timer = setTimeout(land, WAIT);
  return () => {
    clearTimeout(timer);
    stop();
  };
}

function fly(bowl: HTMLElement, place: HTMLElement, onLanding: () => void) {
  const start = bowl.getBoundingClientRect();
  const end = place.getBoundingClientRect();
  const copy = bowl.cloneNode() as HTMLElement;
  copy.setAttribute("aria-hidden", "true");
  Object.assign(copy.style, {
    position: "fixed",
    zIndex: "50",
    left: `${start.left}px`,
    top: `${start.top}px`,
    width: `${start.width}px`,
    height: `${start.height}px`,
    transformOrigin: "50% 100%",
    filter: "drop-shadow(2px 5px 5px rgb(38 36 33 / 0.3))",
    pointerEvents: "none",
  });
  document.body.append(copy);
  bowl.style.visibility = "hidden";

  // It lands on the line, and is still a bowl for a moment. Only then it gets as small as a full stop.
  const middle = start.left + start.width / 2;
  const line = parseFloat(getComputedStyle(place).fontSize);
  const down = end.bottom - 0.3 * line - start.bottom;
  const small = (1.15 * line) / start.height;
  const tiny = (0.17 * line) / start.height;
  const across = end.left + (small * start.width) / 2 - middle;
  const toStop = end.left + end.width / 2 - middle;
  const steps = 30;
  const flight = Array.from({ length: steps + 1 }, (_, step) => {
    const time = step / steps;
    const way = time * time * (3 - 2 * time);
    const lift = -Math.sin(Math.PI * time) * Math.min(90, 40 + Math.abs(across) * 0.16);
    return {
      offset: 0.6 * time,
      transform:
        `translate(${across * way}px, ${down * way * way + lift}px) ` +
        `rotate(${Math.sin(Math.PI * time) * Math.sign(across || 1) * 14}deg) scale(${1 + (small - 1) * way})`,
    };
  });
  // As a bowl it stands right after the last letter, and as a full stop where a full stop goes.
  const at = `translate(${across}px, ${down}px)`;
  const movement = copy.animate(
    [
      ...flight,
      { offset: 0.65, transform: `${at} scale(${small * 1.16}, ${small * 0.8})` },
      { offset: 0.71, transform: `${at} scale(${small * 0.95}, ${small * 1.07})` },
      { offset: 0.76, transform: `${at} scale(${small})` },
      { offset: 0.92, transform: `${at} scale(${small})` },
      { offset: 1, transform: `translate(${toStop}px, ${down}px) scale(${tiny})` },
    ],
    { duration: 2100, easing: "linear", fill: "both" },
  );
  const stop = () => {
    movement.cancel();
    copy.remove();
    bowl.style.visibility = "";
  };
  movement.onfinish = () => {
    stop();
    onLanding();
  };
  return stop;
}
