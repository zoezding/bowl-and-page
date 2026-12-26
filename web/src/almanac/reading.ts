import type { Mat } from "./book";

/** A few sentences that are read together, from `first` to `last`. */
export interface Stop {
  first: number;
  last: number;
}

/** The sentence that makes something stand up. A test checks that there always is one. */
export const sentenceOf = (text: string[], thing: Mat["holds"][number]) => {
  const words = (thing.says ?? thing.word).toLowerCase();
  return text.findIndex((sentence) => sentence.toLowerCase().includes(words));
};

const LONGEST_STOP = 44;

/** Reading stops wherever something new has stood up, or after 44 words. */
export function stopsOf(text: string[], mats: Mat[]): Stop[] {
  const standing = new Set(mats.flatMap((mat) => mat.holds.map((thing) => sentenceOf(text, thing))));
  const stops: Stop[] = [];
  let words = 0;
  text.forEach((sentence, index) => {
    const count = sentence.split(/\s+/).length;
    const stop = stops.at(-1);
    if (!stop || standing.has(stop.last) || words + count > LONGEST_STOP) {
      stops.push({ first: index, last: index });
      words = count;
    } else {
      stop.last = index;
      words += count;
    }
  });
  return stops;
}
