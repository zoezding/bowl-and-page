import type { Schemas } from "../api/server";
import { inWords } from "../today/days.ts";

export type Week = Schemas["Week"];
export type Day = Schemas["WeekDay"];
type Entry = Schemas["WeekEntry"];
type Meal = Schemas["WeekMeal"];
type Food = Schemas["WeekFood"];

/** Where the sun stands for each time of the day. */
export const SUN = { mornings: 8, middays: 12.5, evenings: 20.5 };
export type Time = keyof typeof SUN;

/** Where it stands while they look at the whole week. */
export const NO_TIME = 10.5;

/** A breakfast is before 11, as in `product/week.md`, but a snack in the night isn't one. */
export const timeAt = (hour: number): Time =>
  hour < 4 || hour >= 16 ? "evenings" : hour < 11 ? "mornings" : "middays";

export const isTime = (about: string): about is Time => about in SUN;

// What someone looks at is one word: `mornings`, a food badge such as `eggs`, or a food group such as `grain-foods`.

const isAt = ({ time }: Meal, about: Time) => timeAt(Number(time.split(":")[0])) === about;
const isOne = ({ badge, group }: Food, about: string) => badge === about || group === about;

const foodsAbout = (meal: Meal, about?: string) =>
  !about ? meal.foods : isTime(about) ? (isAt(meal, about) ? meal.foods : []) : meal.foods.filter((food) => isOne(food, about));

/** Whether an entry keeps its colour while the others fade. */
export const isAbout = ({ meals }: Entry, about?: string) =>
  !about || meals.some((meal) => (isTime(about) ? isAt(meal, about) : foodsAbout(meal, about).length > 0));

/** A food that stands on its day. */
export interface Standing {
  /** Which one of the day it is: the entry, the meal and the food. */
  key: string;
  badge: string;
  name: string;
}

/** Four are enough, or they would be too small to tell apart. */
const MOST = 4;
/** Beef noodle soup is a bowl of noodles first. */
const DISHES = ["noodles", "tortillas"];

/**
 * Who stands on a day: one food of each meal, and then more of them, which are smaller. Those that belong to a food
 * group come before the others.
 */
export function standing(day: Day, about?: string): { meals: Standing[]; more: Standing[] } {
  const all = day.entries.flatMap(({ meals }, entry) =>
    meals.map((meal, place) => {
      const isDish = (food: Food) => DISHES.includes(food.badge ?? "");
      return meal.foods
        .map((food, i) => ({ food, key: `${entry}-${place}-${i}` }))
        .filter(({ food }) => food.badge && foodsAbout(meal, about).includes(food))
        .sort((a, b) => Number(isDish(b.food)) - Number(isDish(a.food)));
    }),
  );
  const shown = ({ food, key }: { food: Food; key: string }) => ({ key, badge: food.badge!, name: food.name! });
  const meals = all.flatMap(([first]) => first ?? []).slice(0, MOST - 1);
  const more = all
    .flatMap(([, ...others]) => others)
    .sort((a, b) => Number(!!b.food.group) - Number(!!a.food.group))
    .slice(0, MOST - meals.length);
  return { meals: meals.map(shown), more: more.map(shown) };
}

const NUMBERS = ["no", "one", "two", "three", "four", "five", "six", "seven"];
const capital = (words: string) => words.charAt(0).toUpperCase() + words.slice(1);
const list = (words: string[]) => (words.length > 1 ? `${words.slice(0, -1).join(", ")} and ${words.at(-1)}` : words[0]);

/** "Eggs on Monday, Wednesday, Thursday and Saturday." Or "Six mornings: all but Sunday." */
export function daysWith({ days, counts }: Week, about: string) {
  const isThere = ({ entries }: Day) => entries.some((entry) => isAbout(entry, about));
  const weekdays = (some: Day[]) => list(some.map(({ date }) => inWords(date, { weekday: "long" })));
  const those = weekdays(days.filter(isThere));
  const others = weekdays(days.filter((day) => !isThere(day)));
  const count = days.filter(isThere).length;
  if (isTime(about)) {
    if (count === 0) return `Nothing in the ${about} this week.`;
    if (count === 7) return `All seven ${about}.`;
    const number = capital(NUMBERS[count]!);
    return `${number} ${count === 1 ? about.slice(0, -1) : about}: ${count < 5 ? those : `all but ${others}`}.`;
  }
  const foods = days.flatMap(({ entries }) => entries.flatMap(({ meals }) => meals.flatMap((meal) => meal.foods)));
  const name = foods.find(({ badge }) => badge === about)?.name ?? counts?.find((words) => words.about === about)?.words;
  const on = count === 7 ? "all seven days" : count < 5 ? those : `every day but ${others}`;
  return `${capital(name ?? "")} on ${on}.`;
}

/** "January 4 to 10", and "December 28 to January 3". On paper it has the year, too. */
export function nameOfWeek(monday: string, hasYear = false) {
  const sunday = new Date(+new Date(monday) + 6 * 24 * 60 * 60 * 1000).toISOString().slice(0, 10);
  const isOneMonth = monday.slice(5, 7) === sunday.slice(5, 7);
  const end = inWords(sunday, isOneMonth ? { day: "numeric" } : { month: "long", day: "numeric" });
  const [first, last] = [monday, sunday].map((date) => (hasYear ? `, ${date.slice(0, 4)}` : ""));
  // Only the week of New Year has two.
  return `${inWords(monday, { month: "long", day: "numeric" })}${first === last ? "" : first} to ${end}${last}`;
}
