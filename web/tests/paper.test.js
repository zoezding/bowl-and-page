import assert from "node:assert/strict";
import { test } from "node:test";
import { placesOf } from "../src/paper/rows.ts";
import { nameOfWeek } from "../src/week/looking.ts";

const usual = { breakfast: "08:00", lunch: "12:00", dinner: "18:00" };
const eatenAt = (...times) => ({ words: "Toast", time: times[0], meals: times.map((time) => ({ time, foods: [] })), feelings: [] });
const rowOf = (entry, mealtimes) => [...placesOf(entry, mealtimes).keys()].join(" and ");

test("a meal belongs to the closest mealtime, and a snack to none", () => {
  const rows = { "6:00": "breakfast", "9:55": "breakfast", "10:30": "lunch", "14:00": "lunch", "14:01": "snacks", "15:30": "snacks",
    "16:00": "dinner", "20:00": "dinner", "20:05": "snacks", "0:30": "snacks" };
  for (const [time, row] of Object.entries(rows)) assert.equal(rowOf(eatenAt(time), usual), row, time);
});

test("their own mealtimes count, also around midnight", () => {
  const late = { breakfast: "11:30", lunch: "16:00", dinner: "23:00" };
  assert.equal(rowOf(eatenAt("12:30"), late), "breakfast");
  assert.equal(rowOf(eatenAt("0:45"), late), "dinner");
  assert.equal(rowOf(eatenAt("1:15"), late), "snacks");
});

test("an entry with two meals is in both rows, each with its time", () => {
  assert.deepEqual([...placesOf(eatenAt("8:10", "12:40"), usual)], [["breakfast", "8:10"], ["lunch", "12:40"]]);
  assert.deepEqual([...placesOf(eatenAt("15:00", "21:30"), usual)], [["snacks", "15:00"]]);
});

test("what isn't about eating has its own row", () => {
  assert.deepEqual([...placesOf({ ...eatenAt("8:00"), meals: [] }, usual)], [["also written", "8:00"]]);
});

test("on paper a week has its year", () => {
  assert.equal(nameOfWeek("2027-01-04", true), "January 4 to 10, 2027");
  assert.equal(nameOfWeek("2026-12-28", true), "December 28, 2026 to January 3, 2027");
});
