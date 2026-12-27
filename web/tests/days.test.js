import assert from "node:assert/strict";
import { test } from "node:test";
import { opensAt } from "../src/today/days.ts";

const day = (date, ...ids) => ({ date, entries: ids.map((id) => ({ id })) });
const empty = day("2026-12-24");
const past = [day("2026-12-23", "tea"), day("2026-12-21", "soup")];

test("the book opens at today", () => {
  assert.equal(opensAt([empty, ...past], false), "today");
  assert.equal(opensAt([day("2026-12-24", "toast"), ...past], false), "today");
});

test("with nothing left to write, it opens at the latest day with an entry", () => {
  assert.equal(opensAt([empty, ...past], true), "2026-12-23");
  assert.equal(opensAt([day("2026-12-24", "toast"), ...past], true), "today");
  assert.equal(opensAt([empty], true), "today");
});
