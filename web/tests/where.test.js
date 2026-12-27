import assert from "node:assert/strict";
import { test } from "node:test";
import { latestLine, shortDay, when, whereFrom } from "../src/almanac/where.ts";

test("a day has a name for a week, and then a date", () => {
  const today = "2027-01-07";
  assert.equal(when("2027-01-07", today), "today");
  assert.equal(when("2027-01-06", today), "Wednesday");
  assert.equal(when("2027-01-01", today), "Friday");
  // Another Thursday, like today.
  assert.equal(when("2026-12-31", today), "December 31");
  // After a flight to the west, a meal can be from tomorrow.
  assert.equal(when("2027-01-08", today), "January 8");
  assert.equal(shortDay("2027-01-07"), "Thu, Jan 7");
});

test("a page says where it came from", () => {
  const meal = { date: "2027-01-07", name: "beef noodle soup" };
  assert.equal(whereFrom({ id: "iron", meal }, "2027-01-07"), "From today’s beef noodle soup, ");
  assert.equal(whereFrom({ id: "link-or-cause", heard: true, meal }, "2027-01-07"), "From what you heard, ");
  assert.equal(whereFrom({ id: "iron" }, "2027-01-07"), "From what you wrote, ");
});

test("the margin says what they had, or what they wrote", () => {
  const toast = { date: "2027-01-07", words: "Avocado toast!" };
  const line = (margin) => latestLine(margin, "2027-01-07");
  // Letter for letter.
  assert.equal(line({ latest: toast, isMeal: true }), "You had this today: “Avocado toast!”");
  assert.equal(line({ latest: toast, isMeal: false }), "You wrote this today: “Avocado toast!”");
  const tuesday = { ...toast, date: "2027-01-05" };
  assert.equal(line({ latest: tuesday, isMeal: true }), "You had this on Tuesday: “Avocado toast!”");
  const longAgo = { ...toast, date: "2026-12-04" };
  assert.equal(line({ latest: longAgo, isMeal: true }), "You had this on December 4: “Avocado toast!”");
  assert.equal(line({ note: "" }), "");
});
