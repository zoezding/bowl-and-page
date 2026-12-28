/**
 * How large the bowl is beside each paragraph, and what time it is on the page: noon at first, and a lamp at the end.
 * With the last paragraph the bowl becomes the full stop, so until it hops it keeps the size it had.
 */
export const steps = [
  { size: 1, hour: 12 },
  { size: 0.62, hour: 15.5 },
  { size: 0.37, hour: 17.6 },
  { size: 0.2, hour: 19 },
  { size: 0.2, hour: 21 },
];

/** The ending is the closing of the last chapter, one sentence for each step. Only the third step has two. */
export const inParagraphs = (closing: string[]) => [
  ...closing.slice(0, 2),
  closing.slice(2, 4).join(" "),
  ...closing.slice(4),
];

/** How long the bowl waits before it goes on by itself: longer at first, and then as long as reading takes. */
export const waitAfter = (paragraph: string, isFirst: boolean) =>
  isFirst ? 8000 : 2500 + 330 * paragraph.split(" ").length;
