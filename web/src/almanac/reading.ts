import type { Mat, Section } from "./book";

/** The sentence that talks about something. A test checks that there always is one. */
export const sentenceOf = (text: string[], thing: { word: string; says?: string }) => {
  const words = (thing.says ?? thing.word).toLowerCase();
  return text.findIndex((sentence) => sentence.toLowerCase().includes(words));
};

/** *Carbs become glucose* and *Insulin* are about an order. Their mats are called 1, 2, 3. */
export const isAboutOrder = (mats: Mat[]) => mats.every(({ name }, index) => name === `${index + 1}`);

/**
 * How many stand out from the crowd. The page starts with the first number of the text.
 * Pointing at a sentence with another number shows that one.
 */
export const crowdAt = (text: string[], crowd: NonNullable<Section["crowd"]>, pointed: number | null) =>
  crowd.find((one) => sentenceOf(text, one) === pointed) ?? crowd[0]!;
