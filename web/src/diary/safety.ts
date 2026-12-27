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
  return [emergency, crisis].find(({ phrases }) => phrases.some((phrase) => plain.includes(phrase)))
    ?.reply;
}
