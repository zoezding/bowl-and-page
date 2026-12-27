import assert from "node:assert/strict";
import test from "node:test";
import { shelfFor } from "../src/almanac/shelf.ts";

const foods = ["bread", "eggs", "fish", "rice"].map((id) => ({ id, name: id, fact: "", sections: [] }));
const some = { rice: "2026-12-24", water: "2026-12-24", bread: "2026-12-25" };
const shelf = (stickers, choice) => {
  const { food, shown, ...others } = shelfFor(foods, stickers, { wantsAll: false, isStopped: false, ...choice });
  return { food: food?.id, shown: shown.map(({ id }) => id).join(" "), ...others };
};
const all = "bread eggs fish rice";

test("Without a food of their own, all of them stand there", () => {
  const book = { food: "bread", shown: all, isMine: false, hasTwoLists: false, showsMine: false };
  assert.deepEqual(shelf({}), book);
  assert.deepEqual(shelf({ water: "2026-12-24" }), book);
  assert.deepEqual(shelf({}, { id: "fish" }), { ...book, food: "fish" });
});

test("Only theirs, from A to Z, until they ask for the others", () => {
  const mine = { food: "bread", shown: "bread rice", isMine: true, hasTwoLists: true, showsMine: true };
  assert.deepEqual(shelf(some), mine);
  assert.deepEqual(shelf(some, { id: "rice" }), { ...mine, food: "rice" });
  // The words stay about the same food.
  assert.deepEqual(shelf(some, { wantsAll: true }), { ...mine, shown: all, showsMine: false });
  const onlyRice = { rice: "2026-12-24" };
  assert.deepEqual([shelf(onlyRice).food, shelf(onlyRice, { wantsAll: true }).food], ["rice", "rice"]);
});

test("One they haven't written is among all of them", () => {
  assert.deepEqual(shelf(some, { id: "fish" }), {
    food: "fish", shown: all, isMine: false, hasTwoLists: true, showsMine: false,
  });
  assert.equal(shelf(some, { id: "zebra" }).food, undefined);
});

test("With all of them written, there is no second list", () => {
  const every = Object.fromEntries(foods.map(({ id }) => [id, "2026-12-24"]));
  assert.deepEqual(shelf(every, { id: "fish" }), {
    food: "fish", shown: all, isMine: true, hasTwoLists: false, showsMine: false,
  });
});

test("In a hard time nothing says what they haven't written", () => {
  assert.deepEqual(shelf(some, { isStopped: true }), {
    food: "bread", shown: all, isMine: true, hasTwoLists: false, showsMine: false,
  });
  assert.equal(shelf({ rice: "2026-12-24" }, { isStopped: true }).food, "bread");
});
