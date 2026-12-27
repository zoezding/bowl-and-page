import facts from "../../../content/food-facts/food-facts.json";
import table from "../../../content/table.json";

/** The foods on the table, with the small fact each one tells. */
export interface Food {
  name: string;
  /** A drawing in `src/pictures/`. It has the name of its food badge. */
  picture: string;
  /** How tall the picture is when it is 1 wide. */
  ratio: number;
  /** On the small card under it. `fact` is the answer. */
  question: string;
  fact: string;
}

const ratios = {
  noodles: 1.158,
  eggs: 1.01,
  greens: 0.972,
  meat: 0.852,
  tomatoes: 0.9,
  bread: 0.754,
  coffee: 1.031,
  citrus: 1.051,
  rice: 0.876,
  mushrooms: 0.85,
  berries: 0.935,
  fish: 0.593,
  peppers: 1.18,
  beans: 0.996,
  chocolate: 1.221,
  nuts: 1.042,
};

export type FoodId = keyof typeof ratios;

/** `content/table.json` says which foods there are, and `content/food-facts/` what they tell. */
function read([id, ratio]: [string, number]): [string, Food] {
  const food = table.find((food) => food.id === id);
  const told = facts.find((told) => told.id === food?.picture);
  if (!food || !told?.question) throw new Error(`content/ has no ${id} for the table`);
  const { name, picture } = food;
  return [id, { name, picture, ratio, question: told.question, fact: told.fact }];
}

export const foods = Object.fromEntries(Object.entries(ratios).map(read)) as Record<FoodId, Food>;
