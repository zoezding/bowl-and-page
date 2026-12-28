import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { inParagraphs, steps, waitAfter } from "../src/almanac/ending.ts";

const chapters = JSON.parse(readFileSync(new URL("../../content/chapters.json", import.meta.url), "utf8"));
const { closing } = chapters.at(-1);

test("the last page has every word of the ending, and a bowl for each paragraph", () => {
  const paragraphs = inParagraphs(closing);
  assert.equal(paragraphs.join(" "), closing.join(" "));
  assert.equal(paragraphs.length, steps.length);
  // "When one does" needs the sentence before it.
  assert.ok(paragraphs.every((paragraph) => !paragraph.startsWith("When one does")));
});

test("the bowl becomes the last full stop, so there is one, and one only", () => {
  assert.match(inParagraphs(closing).at(-1), /[^.]\.$/);
});

test("the bowl only gets smaller, and the day only later", () => {
  for (const [index, { size, hour }] of steps.entries()) {
    if (index === 0) continue;
    assert.ok(size <= steps[index - 1].size && hour > steps[index - 1].hour);
  }
});

test("whoever doesn't tap has time to read", () => {
  // About 180 words a minute, and a moment to look at the bowl.
  assert.equal(waitAfter("You started with a plate and ended with a headline.", true), 8000);
  assert.equal(waitAfter("Keep writing down whatever you eat.", false), 4480);
});
