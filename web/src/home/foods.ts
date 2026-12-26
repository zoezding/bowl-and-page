import facts from "../../../content/food-facts/food-facts.json";

/** The foods on the table, with the small fact each one tells. */
export interface Food {
  name: string;
  /** In `pictures/`. */
  picture: string;
  /** How tall the picture is when it is 1 wide. */
  ratio: number;
  /** On the small card under it. `fact` is the answer. */
  question: string;
  fact: string;
}

/** The question and the fact of a food badge, as `content/food-facts/` has them. */
function tell(badge: string) {
  const food = facts.find(({ id }) => id === badge);
  if (!food?.question) throw new Error(`content/food-facts has no question about ${badge}`);
  return { question: food.question, fact: food.fact };
}

export const foods = {
  noodles: {
    name: "Noodles",
    picture: "noodles.webp",
    ratio: 1.158,
    ...tell("noodles"),
  },
  eggs: {
    name: "Eggs",
    picture: "eggs.webp",
    ratio: 1.01,
    ...tell("eggs"),
  },
  greens: {
    name: "Leafy greens",
    picture: "leafy-greens.webp",
    ratio: 0.972,
    ...tell("leafy-greens"),
  },
  meat: {
    name: "Beef",
    picture: "meat.webp",
    ratio: 0.852,
    ...tell("meat"),
  },
  tomatoes: {
    name: "Tomatoes",
    picture: "tomatoes.webp",
    ratio: 0.9,
    ...tell("tomatoes"),
  },
  bread: {
    name: "Bread",
    picture: "bread.webp",
    ratio: 0.754,
    ...tell("bread"),
  },
  coffee: {
    name: "Coffee",
    picture: "coffee.webp",
    ratio: 1.031,
    ...tell("coffee"),
  },
  citrus: {
    name: "Oranges",
    picture: "citrus.webp",
    ratio: 1.051,
    ...tell("citrus"),
  },
  rice: {
    name: "Rice",
    picture: "rice.webp",
    ratio: 0.876,
    ...tell("rice"),
  },
  mushrooms: {
    name: "Mushrooms",
    picture: "mushrooms.webp",
    ratio: 0.85,
    ...tell("mushrooms"),
  },
  berries: {
    name: "Berries",
    picture: "berries.webp",
    ratio: 0.935,
    ...tell("berries"),
  },
  fish: {
    name: "Fish",
    picture: "fish.webp",
    ratio: 0.593,
    ...tell("fish"),
  },
  peppers: {
    name: "Peppers",
    picture: "peppers.webp",
    ratio: 1.18,
    ...tell("peppers"),
  },
  beans: {
    name: "Beans",
    picture: "beans-and-lentils.webp",
    ratio: 0.996,
    ...tell("beans-and-lentils"),
  },
  chocolate: {
    name: "Chocolate",
    picture: "chocolate.webp",
    ratio: 1.221,
    ...tell("chocolate"),
  },
  nuts: {
    name: "Nuts",
    picture: "nuts.webp",
    ratio: 1.042,
    ...tell("nuts"),
  },
} satisfies Record<string, Food>;

export type FoodId = keyof typeof foods;
