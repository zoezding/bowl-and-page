import assert from "node:assert/strict";
import { test } from "node:test";
import { badgesIn, colourIn, inNumbers, opensAt } from "../src/today/days.ts";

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

test("what they have is counted once, and the first badge comes first", () => {
  const badge = (id) => ({ id, badge: { id: `${id}-badge` } });
  // Last night's tea and this morning's toast are one entry, on two days.
  const days = [
    { date: "2026-12-24", entries: [badge("tea"), { id: "nap" }] },
    { date: "2026-12-23", entries: [badge("soup"), badge("tea")] },
  ];
  assert.equal(inNumbers(days), "3 entries and 2 badges");
  assert.deepEqual(badgesIn(days).map(({ id }) => id), ["soup-badge", "tea-badge"]);
  assert.equal(inNumbers([{ date: "2026-12-24", entries: [badge("tea")] }]), "1 entry and 1 badge");
  assert.equal(inNumbers([empty]), "");
});

test("a right answer colours the badge beside every entry that brought it", () => {
  const days = [
    { date: "2026-12-24", entries: [{ id: "soup", badge: { id: "iron" } }, { id: "nap" }] },
    { date: "2026-12-23", entries: [{ id: "stew", badge: { id: "iron" } }, { id: "tea", badge: { id: "water" } }] },
  ];
  const after = colourIn(days, "soup", "iron", { date: "2026-12-24", lesson: [], sources: [], learned: { start: 0 } });
  const coloured = after.flatMap(({ entries }) => entries.map(({ badge }) => badge?.coloured));
  assert.deepEqual(coloured.map((one) => one?.date), ["2026-12-24", undefined, "2026-12-24", undefined]);
  assert.deepEqual(coloured.map((one) => one?.learned?.start), [0, undefined, undefined, undefined]);
});

test("after something serious nobody counts badges", () => {
  const tea = { id: "tea", badge: { id: "water" } };
  const hard = { id: "hard", help: "Call someone." };
  assert.equal(inNumbers([{ date: "2026-12-24", entries: [tea, hard] }]), "2 entries");
  assert.equal(inNumbers([{ ...empty, stopped: "today" }, { date: "2026-12-23", entries: [tea] }]), "1 entry");
});
