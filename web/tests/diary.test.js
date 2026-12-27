import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { isInsideAnApp } from "../src/diary/chatApp.ts";
import { isEmergency, messageFor, piecesOf } from "../src/diary/safety.ts";

/** The Swift tests read the same sentences. */
const read = (name) => JSON.parse(readFileSync(new URL(`../../content/${name}.json`, import.meta.url), "utf8"));
const messages = ["emergency", "crisis"].map(read);

test("the messages that can't wait come up when they should", () => {
  for (const { reply, shouldMatch, shouldNotMatch } of messages) {
    for (const words of shouldMatch) assert.equal(messageFor(words), reply, words);
    for (const words of shouldNotMatch) assert.equal(messageFor(words), undefined, words);
  }
});

test("an emergency comes before everything", () => {
  assert.equal(messageFor("I want to die and I can’t breathe"), messages[0].reply);
});

test("every number and address in the messages can be tapped", () => {
  const { safety } = read("replies");
  const links = (message) => piecesOf(message).flatMap(({ words, to }) => (to ? `${words} ${to}` : []));
  assert.deepEqual(links(messages[0].reply), ["911 tel:911"]);
  assert.deepEqual(links(messages[1].reply), ["988 tel:988", "911 tel:911"]);
  assert.deepEqual(links(safety.restricting), [
    "1-866-633-4220 tel:+1-866-633-4220",
    "nedic.ca https://nedic.ca",
    "1-866-662-1235 tel:+1-866-662-1235",
    "allianceforeatingdisorders.com https://www.allianceforeatingdisorders.com",
    "988 tel:988",
    "911 tel:911",
  ]);
  assert.deepEqual(links(safety.dizzyOrShaky), ["911 tel:911", "811 tel:811"]);
  assert.deepEqual(links(safety.sickAfterEating), ["911 tel:911", "811 tel:811"]);
});

test("nobody sees the signs around bold words and links", () => {
  for (const message of [...messages.map(({ reply }) => reply), ...Object.values(read("replies").safety)]) {
    const shown = piecesOf(message);
    for (const { words } of shown) assert.doesNotMatch(words, /\*|\[|\]\(/);
    assert.equal(shown.at(-1).isBold, false);
  }
  assert.deepEqual(piecesOf("**Call 911** if"), [
    { words: "Call ", isBold: true },
    { words: "911", isBold: true, to: "tel:911" },
    { words: " if", isBold: false },
  ]);
});

test("only an emergency stands there in big letters", () => {
  assert.deepEqual(messages.map(({ reply }) => isEmergency(reply)), [true, false]);
});

const iPhone = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko)";
const android = "AppleWebKit/537.36 (KHTML, like Gecko)";

test("a page inside a chat app is noticed", () => {
  for (const browser of [
    `${iPhone} Mobile/15E148 MicroMessenger/8.0.50(0x1800323b) NetType/WIFI Language/en`,
    `${iPhone} Mobile/15E148 Instagram 350.0.0.30.90 (iPhone15,2; iOS 18_5; en_US)`,
    `${iPhone} Mobile/15E148`,
    `Mozilla/5.0 (Linux; Android 15; Pixel 9; wv) ${android} Version/4.0 Chrome/140.0.0.0 Mobile Safari/537.36`,
  ]) {
    assert.equal(isInsideAnApp(browser), true, browser);
  }
});

test("a real browser is left alone", () => {
  for (const browser of [
    `${iPhone} Version/18.5 Mobile/15E148 Safari/604.1`,
    `${iPhone} CriOS/140.0.0.0 Mobile/15E148 Safari/604.1`,
    `Mozilla/5.0 (Linux; Android 10; K) ${android} Chrome/140.0.0.0 Mobile Safari/537.36`,
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15",
  ]) {
    assert.equal(isInsideAnApp(browser), false, browser);
  }
});
