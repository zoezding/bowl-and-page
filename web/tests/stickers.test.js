import assert from "node:assert/strict";
import { test } from "node:test";
import { forChapters, isFinished, together } from "../src/almanac/together.ts";

test("stickers of this browser and of the server are one pile", () => {
  const here = { water: "2026-12-24", fats: "2026-12-26" };
  const kept = [
    { id: "fats", date: "2026-12-25" },
    { id: "iron", date: "2026-12-26" },
    { id: "water", date: "2026-12-27" },
  ];
  // The earlier day is on the stamp, and the latest one comes last.
  assert.deepEqual(Object.entries(together(here, kept)), [
    ["water", "2026-12-24"],
    ["fats", "2026-12-25"],
    ["iron", "2026-12-26"],
  ]);
  assert.deepEqual(together({}, []), {});
  assert.equal(here.fats, "2026-12-26");
});

test("the book is finished once every page is coloured in", () => {
  const chapters = [{ sections: [{ id: "water" }, { id: "iron" }] }, { sections: [{ id: "fats" }] }];
  const stickers = { water: "2026-12-24", fats: "2026-12-26", rice: "2026-12-26" };
  assert.equal(isFinished(chapters, stickers), false);
  assert.equal(isFinished(chapters, { ...stickers, iron: "2026-12-27" }), true);
});

test("a chapter and the whole book bring a hidden badge, on the day they were finished", () => {
  const chapters = [{ sections: [{ id: "water" }, { id: "iron" }] }, { sections: [{ id: "fats" }] }];
  assert.deepEqual(forChapters(chapters, { water: "2026-12-24" }), []);
  assert.deepEqual(forChapters(chapters, { water: "2026-12-26", iron: "2026-12-24" }), [
    { id: "page-turned", date: "2026-12-26" },
  ]);
  assert.deepEqual(forChapters(chapters, { water: "2026-12-26", iron: "2026-12-24", fats: "2026-12-25" }), [
    { id: "page-turned", date: "2026-12-25" },
    { id: "the-last-page", date: "2026-12-26" },
  ]);
});
