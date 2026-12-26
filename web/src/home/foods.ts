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

// Each source was opened and compared with its fact on 26 December 2026. The list is in
// specs/000-live-site/facts.md. No fact says whether a food is good for you.
export const foods = {
  noodles: {
    name: "Noodles",
    picture: "noodles.webp",
    ratio: 1.158,
    question: "How old can a bowl of noodles be?",
    fact: "Archaeologists in China found a bowl of noodles about 4,000 years old.",
  },
  eggs: {
    name: "Eggs",
    picture: "eggs.webp",
    ratio: 1.01,
    question: "What do a hen’s earlobes tell you about her eggs?",
    fact: "A hen’s earlobes often hint at the colour of her eggs.",
  },
  greens: {
    name: "Leafy greens",
    picture: "leafy-greens.webp",
    ratio: 0.972,
    question: "What do kale, cabbage and broccoli have in common?",
    fact: "Kale, cabbage and broccoli are all one species, bred into different shapes.",
  },
  meat: {
    name: "Beef",
    picture: "meat.webp",
    ratio: 0.852,
    question: "If it isn’t blood, what makes raw beef red?",
    fact: "Most of the red in raw meat isn’t blood. It’s a protein called myoglobin.",
  },
  tomatoes: {
    name: "Tomatoes",
    picture: "tomatoes.webp",
    ratio: 0.9,
    question: "What does a botanist call a tomato?",
    fact: "To a botanist, a tomato is a berry.",
  },
  bread: {
    name: "Bread",
    picture: "bread.webp",
    ratio: 0.754,
    question: "What makes the holes in bread?",
    fact: "Yeast eats the sugars in dough and gives off gas. The holes are the bubbles.",
  },
  coffee: {
    name: "Coffee",
    picture: "coffee.webp",
    ratio: 1.031,
    question: "What fruit does a coffee bean come from?",
    fact: "A coffee bean is the seed of a small fruit called a coffee cherry.",
  },
  citrus: {
    name: "Oranges",
    picture: "citrus.webp",
    ratio: 1.051,
    question: "Which two fruits made the first orange?",
    fact: "The orange began as a cross between a mandarin and a pomelo.",
  },
  rice: {
    name: "Rice",
    picture: "rice.webp",
    ratio: 0.876,
    question: "Why are rice fields flooded?",
    fact: "Rice fields are flooded partly to keep weeds down.",
  },
  mushrooms: {
    name: "Mushrooms",
    picture: "mushrooms.webp",
    ratio: 0.85,
    question: "If a mushroom isn’t a plant, what is it?",
    fact: "Mushrooms aren’t plants. They’re fungi, a kingdom of their own.",
  },
  berries: {
    name: "Berries",
    picture: "berries.webp",
    ratio: 0.935,
    question: "What are the “seeds” on a strawberry?",
    fact: "Each “seed” on a strawberry is really a tiny fruit.",
  },
  fish: {
    name: "Fish",
    picture: "fish.webp",
    ratio: 0.593,
    question: "Where do salmon get their colour?",
    fact: "Salmon get their colour from what they eat.",
  },
  peppers: {
    name: "Peppers",
    picture: "peppers.webp",
    ratio: 1.18,
    question: "Why is a green pepper green?",
    fact: "A green pepper is usually one that hasn’t ripened yet.",
  },
  beans: {
    name: "Beans",
    picture: "beans-and-lentils.webp",
    ratio: 0.996,
    question: "How do bean plants get food out of the air?",
    fact: "Bacteria on bean roots turn nitrogen from the air into food for the plant.",
  },
  chocolate: {
    name: "Chocolate",
    picture: "chocolate.webp",
    ratio: 1.221,
    question: "What happens to cacao beans before they’re roasted?",
    fact: "Cacao beans are fermented before roasting. Much of the flavour starts there.",
  },
  nuts: {
    name: "Nuts",
    picture: "nuts.webp",
    ratio: 1.042,
    question: "Do peanuts grow on trees?",
    fact: "Peanuts grow underground, and they’re related to peas.",
  },
} satisfies Record<string, Food>;

export type FoodId = keyof typeof foods;
