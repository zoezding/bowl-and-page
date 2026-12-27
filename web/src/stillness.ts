/** Did someone turn motion off in their system? Then we show the end state at once. */
export const prefersStillness = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

/** How the window scrolls to something. */
export const glide = () => (prefersStillness() ? "auto" : "smooth");
