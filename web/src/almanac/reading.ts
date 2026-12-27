import type { Mat, Section } from "./book";

/** A few sentences that are read together, from `first` to `last`. */
export interface Stop {
  first: number;
  last: number;
}

/** The sentence that makes something stand up. A test checks that there always is one. */
export const sentenceOf = (text: string[], thing: { word: string; says?: string }) => {
  const words = (thing.says ?? thing.word).toLowerCase();
  return text.findIndex((sentence) => sentence.toLowerCase().includes(words));
};

/** *Carbs become glucose* and *Insulin* are about an order. Their mats are called 1, 2, 3. */
export const isAboutOrder = (mats: Mat[]) => mats.every(({ name }, index) => name === `${index + 1}`);

const LONGEST_STOP = 44;

/** Reading stops wherever something new has stood up, or after 44 words. */
export function stopsOf(text: string[], mats: Mat[], crowd: Section["crowd"] = []): Stop[] {
  const things = [...mats.flatMap((mat) => mat.holds.filter((thing) => !thing.practice)), ...crowd];
  const standing = new Set(things.map((thing) => sentenceOf(text, thing)));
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

/** How many stand out from the crowd at this stop: the last number that the text has named. */
export function crowdAt(text: string[], crowd: NonNullable<Section["crowd"]>, stop: Stop) {
  const now = crowd.findLast((one) => sentenceOf(text, one) <= stop.last);
  return { count: now?.count ?? 0, words: now?.word ?? "" };
}
