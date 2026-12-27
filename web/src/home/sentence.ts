import table from "../../../content/table.json" with { type: "json" };
import type { FoodId } from "./foods";

// Which foods of the table a sentence names, and how it changes when someone moves one. The page
// does this by itself: nothing is sent before they press the button.

const known = table.map(({ id, name, words }) => ({
  food: id as FoodId,
  name: name.toLowerCase(),
  /** `content/table.json` has one of each, so an s or es at the end counts too. */
  words: new RegExp(`\\b(?:${words.join("|")})(?:e?s)?\\b`, "gi"),
}));
const find = (food: FoodId) => known.find((one) => one.food === food)!;

/** In the order they come up. */
export const foodsIn = (sentence: string): FoodId[] =>
  known
    .map(({ food, words }) => ({ food, at: sentence.search(words) }))
    .filter(({ at }) => at >= 0)
    .sort((one, other) => one.at - other.at)
    .map(({ food }) => food);

/** Foods that aren't on the table, and dishes with a word in them that is. `content/foods.json` has them all. */
const others = new RegExp(
  "\\b(?:acai|anchov(?:y|ies)|banana|basmati|bean (?:curd|sprout)|beet|blackberr(?:y|ies)|broccoli|bun|burger|burrito|" +
    "cake|cantaloupe|capsicum|carrot|cassava|chai latte|chai|char siu|chard|cheddar|cheese|chicken|chill?i|chip|" +
    "chorizo|choy sum|coke|cola|coleslaw|croissant|cupcake|daikon|dal|dough?nut|donut|duck|edamame|enoki|falafel|" +
    "feta|fish (?:oil|sauce)|flat white|flatbread|fries|fruit salad|garlic|gelato|granola|green bean|halibut|ho fun|" +
    "honeydew|hot (?:chocolate|dog|sauce)|ice cream|jalape[nñ]o|juice|kefir|kimchi|lo mein|lotus root|lox|mackerel|" +
    "marinara|matcha latte|matcha|melon|milk|mozzarella|muesli|muffin|mutton|naan|natto|oat|oatmeal|olive oil|" +
    "oyster sauce|pak choi|paneer|parmesan|pasta sauce|pastr(?:y|ies)|pecan|pepperoni|pie|pita|plantain|pop|" +
    "porridge|potato|quinoa|radish|ricotta|roll|romaine|roti|salad dressing|salami|salsa|sambal|sardine|" +
    "sauerkraut|shake|smoothie|soda|soy sauce|soybean|soymilk|sriracha|string bean|taco|tamari|taro|tea latte|tea|" +
    "tempeh|tilapia|tofu|tortilla|trail mix|turkey|vermicelli|watermelon|wrap|yam|yogh?urt|yuca)(?:e?s)?\\b",
  "gi",
);

/**
 * The food whose question shows on the table, because Today tells about that one: the first of the sentence. A dish
 * counts as its last word, so beef noodle soup is noodles. The server has the same rule in `FoodTable.swift`.
 */
export function asksAbout(sentence: string): FoodId | undefined {
  const found = [{ food: undefined, words: others }, ...known]
    .flatMap(({ food, words }) =>
      [...sentence.matchAll(words)].map(({ 0: { length }, index }) => ({ food, start: index, end: index + length })),
    )
    // The longer one first, so hot chocolate isn't chocolate.
    .sort((one, other) => one.start - other.start || other.end - one.end);
  let [first] = found;
  for (const next of found) {
    if (!first || next.start < first.end) continue;
    if (!/^[ -]+(?:fried )?$/i.test(sentence.slice(first.end, next.start))) break;
    first = next;
  }
  return first?.food;
}

/** They put a food on the plate or took it off, and the sentence follows. */
export function toggle(sentence: string, food: FoodId): string {
  const words = sentence.trim();
  const foods = foodsIn(words);
  const isThere = foods.includes(food);
  // As long as they typed nothing themselves, it stays a tidy list.
  if (words === listOf(foods)) {
    return listOf(isThere ? foods.filter((other) => other !== food) : [...foods, food]);
  }
  if (isThere) return without(words, food);
  return `${words.replace(/[\s.,;!]+$/, "")}, ${find(food).name}`;
}

function listOf(foods: FoodId[]) {
  const names = foods.map((food) => find(food).name);
  const last = names.pop() ?? "";
  return capital(names.length ? `${names.join(", ")} and ${last}` : last);
}

const capital = (words: string) => words.charAt(0).toUpperCase() + words.slice(1);

/** What joins a food to the rest of a sentence. */
const joint = "(?:[,;]|\\b(?:and|with|plus|on|a|an|some|two|three)\\b)";
const gone = "\uE000";
const atTheStart = new RegExp(`^(?:${joint}\\s*)*${gone}\\s*(?:${joint}\\s*)*`, "i");
const beforeAJoint = new RegExp(`\\s*(?:${joint}\\s*)*${gone}\\s*(?=${joint}|[.!]|$)`, "gi");

/** Its words go, and so does the “with an” in front of them. */
function without(sentence: string, food: FoodId) {
  const rest = sentence
    .replace(find(food).words, gone)
    .replace(atTheStart, "")
    .replace(beforeAJoint, " ")
    .replaceAll(gone, " ")
    .replace(/\s+/g, " ")
    .replace(/ (?=[,;.!])/g, "");
  return capital(rest.trim());
}
