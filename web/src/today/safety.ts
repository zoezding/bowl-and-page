import crisis from "../../../content/crisis.json" with { type: "json" };
import emergency from "../../../content/emergency.json" with { type: "json" };

/**
 * What to say when someone may be in danger. The page looks for this itself, so it works without
 * a network and before anything may be sent. The server looks once more, in
 * `server/Sources/App/Diary/SafetyMessages.swift`, and the two have to do the same.
 */
export function messageFor(sentence: string): string | undefined {
  // Phones write a curly apostrophe, and a sentence may go on in the next line.
  const plain = sentence.toLowerCase().replaceAll("’", "'").split(/\s+/).join(" ");
  // An emergency comes first when a sentence has both.
  return [emergency, crisis].find(({ phrases, butNot }) => {
    // “I want to diet” has “want to die” in it.
    const rest = butNot.reduce((words, harmless: string) => words.replaceAll(harmless, " "), plain);
    return phrases.some((phrase) => rest.includes(phrase));
  })?.reply;
}

/** Only this one stands there in big letters. */
export const isEmergency = (message: string) => message === emergency.reply;

interface Piece {
  words: string;
  isBold: boolean;
  /** Where it leads: a website, or a number to call. */
  to?: string;
}

/**
 * The messages have ** around what is bold, and links as [name](address). Every phone number in them
 * can be tapped.
 */
export function piecesOf(message: string): Piece[] {
  let isBold = false;
  return message
    .split(/(\*\*|\[[^\]]+\]\([^)]+\)|\b(?:1-\d{3}-\d{3}-\d{4}|811|911|988)\b)/)
    .flatMap((words, i) => {
      if (i % 2 === 0) return words ? { words, isBold } : [];
      if (words === "**") {
        isBold = !isBold;
        return [];
      }
      const [, name, address] = /^\[(.+)\]\((.+)\)$/.exec(words) ?? [];
      if (name) return { words: name, isBold, to: address };
      return { words, isBold, to: words.startsWith("1-") ? `tel:+${words}` : `tel:${words}` };
    });
}
