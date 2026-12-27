import assert from "node:assert/strict";
import { test } from "node:test";
import { standing } from "../src/today/standing.ts";

const entry = (id, count) => ({ id, foods: count ? Array.from({ length: count }, (_, i) => `${id}-${i}`) : undefined });
const names = (entries, lookedAt) => standing(entries, lookedAt).map(({ id }) => id).join(" ");

test("everything stands while there is room", () => {
  assert.equal(names([entry("oats", 3), entry("feeling", 0), entry("soup", 4)]), "oats soup");
  assert.equal(names([entry("oats", 4), entry("soup", 4)]), "oats soup");
  assert.equal(names([]), "");
});

test("when it's too much, the earliest entries stop standing", () => {
  const day = [entry("tea", 1), entry("oats", 4), entry("soup", 4), entry("cake", 1)];
  // One that would still fit doesn't stand either, or there would be a hole in the day.
  assert.equal(names(day), "soup cake");
  assert.equal(names(day.slice(1, 3)), "oats soup");
});

test("the one they look at always stays, and in its place", () => {
  const day = [entry("oats", 4), entry("soup", 4), entry("salad", 4)];
  assert.equal(names(day, "salad"), "soup salad");
  assert.equal(names(day, "oats"), "oats salad");
  assert.equal(names(day, "gone"), "soup salad");
});
