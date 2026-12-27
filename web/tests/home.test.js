import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { asksAbout, foodsIn, toggle } from "../src/home/sentence.ts";

const read = (file) => JSON.parse(readFileSync(new URL(`../../content/${file}`, import.meta.url), "utf8"));
const table = read("table.json");

test("every food of the table is found by its own words, and by no other", () => {
  for (const { id, name, words } of table) {
    for (const word of [name, ...words]) assert.deepEqual(foodsIn(word), [id], word);
  }
});

test("the foods of a sentence come in its order", () => {
  assert.deepEqual(foodsIn("Beef noodle soup with an egg and bok choy"), ["meat", "noodles", "eggs", "greens"]);
  assert.deepEqual(foodsIn("Two sandwiches, then BLUEBERRIES"), ["bread", "berries"]);
});

test("only the food that Today tells about asks its question", () => {
  for (const [sentence, food] of [
    ["Beef noodle soup with an egg and bok choy", "noodles"],
    ["Beef and noodles", "meat"],
    ["Egg Fried Rice", "rice"],
    ["Beef-noodle soup", "noodles"],
    ["Rice, eggs and coffee", "rice"],
    ["Chicken noodle soup", "noodles"],
    ["Tofu, rice and eggs", undefined],
    ["Orange juice with toast", undefined],
    ["Hot chocolate", undefined],
    ["Green beans and rice", undefined],
    ["Soup at grandma’s", undefined],
    ["", undefined],
  ]) {
    assert.equal(asksAbout(sentence), food, sentence);
  }
});

test("no food asks in the place of another one", () => {
  for (const { name, also = [], badge } of read("foods.json")) {
    const own = table.find(({ picture }) => picture === badge)?.id;
    // Nobody writes “Fish or oyster sauce”.
    for (const words of [name, ...also].filter((words) => !words.includes(" or "))) {
      assert.ok([own, undefined].includes(asksAbout(words)), words);
      if (badge) assert.ok([own, undefined].includes(asksAbout(`${words}, then chocolate`)), words);
    }
  }
});

test("a part of another word is no food", () => {
  for (const words of ["Eggplant", "Doughnuts", "Coconut", "Salt and pepper", "Price", "Hamster", ""]) {
    assert.deepEqual(foodsIn(words), [], words);
  }
});

test("putting foods on the plate writes a list, and taking them off shortens it", () => {
  const steps = ["rice", "eggs", "coffee", "eggs", "rice", "coffee"];
  const sentences = [];
  steps.reduce((sentence, food) => {
    sentences.push(toggle(sentence, food));
    return sentences.at(-1);
  }, "");
  assert.deepEqual(sentences, [
    "Rice", "Rice and eggs", "Rice, eggs and coffee", "Rice and coffee", "Coffee", "",
  ]);
});

test("what they typed themselves stays", () => {
  assert.equal(toggle("Soup at grandma’s", "eggs"), "Soup at grandma’s, eggs");
  assert.equal(toggle("Had ramen. ", "coffee"), "Had ramen, coffee");
  for (const [before, food, after] of [
    ["Beef noodle soup with an egg", "eggs", "Beef noodle soup"],
    ["Beef noodle soup with an egg", "noodles", "Beef soup with an egg"],
    ["Toast with eggs and coffee", "eggs", "Toast and coffee"],
    ["Toast with eggs, coffee after", "eggs", "Toast, coffee after"],
    ["Two eggs and toast at 8", "eggs", "Toast at 8"],
    ["Toast with a banana and an egg.", "eggs", "Toast with a banana."],
    ["Soup, rice and tofu", "rice", "Soup and tofu"],
  ]) {
    assert.equal(toggle(before, food), after, before);
  }
});

test("a food always comes or goes, so the plate and the sentence agree", () => {
  for (const sentence of ["", "Rice", "Beef noodle soup with an egg", "Eggs, eggs and more eggs!", "...", "a"]) {
    for (const { id } of table) {
      const was = foodsIn(sentence).includes(id);
      assert.equal(foodsIn(toggle(sentence, id)).includes(id), !was, `${sentence} / ${id}`);
    }
  }
});
