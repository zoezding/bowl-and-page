import assert from "node:assert/strict";
import { test } from "node:test";
import { together } from "../src/almanac/together.ts";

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
