/** Toys that "Show me" sends to their place, one after another. */
export const inTurn = (stage, toys, placeFor) => () => {
  const toy = toys.find((one) => !one.on && !one.auto && !one.back);
  if (!toy) return 0;
  const [x, y] = placeFor(toy);
  return stage.fly(toy, x, y);
};

/** Fills the blanks of a sentence, such as `{count}`. */
export const fill = (sentence, blanks) =>
  sentence.replace(/\{(\w+)\}/g, (_, name) => String(blanks[name]));

export const TAU = Math.PI * 2;
