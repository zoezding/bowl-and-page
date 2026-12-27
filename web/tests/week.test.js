import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { daysWith, isAbout, nameOfWeek, standing, timeAt } from "../src/week/looking.ts";

const example = JSON.parse(readFileSync(new URL("../../content/example-week.json", import.meta.url), "utf8"));
const food = (badge, group) => ({ badge, name: badge, group });
const meal = (time, ...foods) => ({ meals: [{ time, foods }] });
const names = (day, about) => {
  const { meals, more } = standing(day, about);
  return [meals, more].map((foods) => foods.map(({ badge }) => badge).join(" ")).join(" + ");
};
const [monday, tuesday, wednesday, thursday, , saturday] = example.days;

test("a breakfast is before 11, and a snack in the night isn't one", () => {
  assert.deepEqual([4, 10.75, 11, 15.75, 16, 22, 3].map(timeAt), [
    "mornings", "mornings", "middays", "middays", "evenings", "evenings", "evenings",
  ]);
});

test("one food of each meal stands, and then more of them", () => {
  assert.equal(names(monday), "yogurt-and-cheese tomatoes + berries bread");
  assert.equal(names(tuesday), "tortillas fish + beans-and-lentils rice", "a burrito, and not beans");
  assert.equal(names(wednesday), "bread citrus noodles + nuts");
  assert.equal(names(thursday), "beans-and-lentils chocolate + rice");
  assert.equal(names(saturday), "beans-and-lentils + ", "dumplings have no picture");
  assert.equal(names({ entries: [] }), " + ");
});

test("four are enough, and those of a food group come first", () => {
  const drinks = meal("8:00", food("bread", "grain-foods"), food("coffee"), food("eggs", "protein-foods"));
  assert.equal(names({ entries: [drinks] }), "bread + eggs coffee");
  const long = { entries: [drinks, drinks, drinks, drinks] };
  assert.equal(names(long), "bread bread bread + eggs");
  // Two of the same are two, or one of them would stand in the place of the other.
  assert.equal(new Set(standing(long).meals.map(({ key }) => key)).size, 3);
});

test("what they look at stands, and nothing else", () => {
  assert.equal(names(monday, "bread"), "bread + ");
  assert.equal(names(tuesday, "protein-foods"), "beans-and-lentils fish + ");
  assert.equal(names(monday, "mornings"), "yogurt-and-cheese + berries");
  assert.equal(names(monday, "evenings"), " + ");
  assert.deepEqual(monday.entries.map((entry) => isAbout(entry, "bread")), [false, true]);
  assert.deepEqual(monday.entries.map((entry) => isAbout(entry, "mornings")), [true, false]);
  assert.deepEqual(monday.entries.map((entry) => isAbout(entry)), [true, true]);
  // Pizza counts for its group without a picture.
  assert.equal(isAbout({ meals: [{ time: "19:00", foods: [{ group: "grain-foods" }] }] }, "grain-foods"), true);
  assert.equal(isAbout({ meals: [] }, "mornings"), false);
});

test("it says on which days", () => {
  assert.equal(daysWith(example, "beans-and-lentils"), "Beans and lentils on Tuesday, Thursday and Saturday.");
  assert.equal(daysWith(example, "chocolate"), "Chocolate on Thursday.");
  assert.equal(daysWith(example, "protein-foods"), "Protein foods on every day but Friday.");
  assert.equal(
    daysWith(example, "vegetables-and-fruits"), "Vegetables and fruits on every day but Thursday and Saturday.");
  assert.equal(daysWith(example, "grain-foods"), "Grain foods on all seven days.");
  assert.equal(daysWith(example, "mornings"), "Four mornings: Monday, Wednesday, Friday and Sunday.");
  assert.equal(daysWith(example, "evenings"), "Five evenings: all but Monday and Thursday.");
  assert.equal(daysWith({ days: [tuesday, thursday] }, "evenings"), "One evening: Tuesday.");
  assert.equal(daysWith({ days: Array(7).fill(tuesday) }, "evenings"), "All seven evenings.");
  assert.equal(daysWith({ days: [tuesday, thursday] }, "mornings"), "Nothing in the mornings this week.");
});

test("a week has a name", () => {
  assert.equal(nameOfWeek("2027-01-04"), "January 4 to 10");
  assert.equal(nameOfWeek("2026-12-28"), "December 28 to January 3");
  // The clocks change that Sunday.
  assert.equal(nameOfWeek("2026-10-26"), "October 26 to November 1");
});
