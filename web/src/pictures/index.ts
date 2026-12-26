// The drawings of foods, cut out of design/canvas/pictures/all-foods.webp.
// Vite turns each file into an address.
const files = import.meta.glob<string>("./*.webp", {
  query: "?url",
  import: "default",
  eager: true,
});

/** The address of a drawing, such as `rice`. */
export const pictureOf = (name: string) => files[`./${name}.webp`];

/** How wide each drawing is when it is 1 tall, so a page doesn't jump once it arrives. */
const widths: Record<string, number> = {
  bananas: 0.925,
  "beans-and-lentils": 1.004,
  berries: 1.07,
  bread: 1.326,
  cake: 0.996,
  chilli: 0.947,
  chips: 0.947,
  chocolate: 0.819,
  citrus: 0.951,
  coffee: 0.97,
  eggs: 0.99,
  fish: 1.685,
  garlic: 0.947,
  "glass-of-water": 0.614,
  "ice-cream": 0.557,
  juice: 0.763,
  "leafy-greens": 1.029,
  meat: 1.174,
  melon: 1.107,
  milk: 0.846,
  mushrooms: 1.177,
  noodles: 0.864,
  nuts: 0.959,
  oats: 1.075,
  "olive-oil": 0.921,
  peppers: 0.848,
  pop: 0.527,
  poultry: 1.471,
  quinoa: 0.982,
  rice: 1.142,
  roots: 0.825,
  "soy-sauce": 0.987,
  tea: 1.232,
  tofu: 1.425,
  tomatoes: 1.111,
  tortillas: 1.239,
  "yogurt-and-cheese": 1.181,
};

export const widthOf = (name: string) => widths[name] ?? 1;
