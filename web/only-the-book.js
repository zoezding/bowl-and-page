// The site without a server. After `vite build --mode book`, this writes what the server would send into `dist/`:
// `book/` with the answers of the API, and one HTML file for each page, whose words are there without JavaScript.
// It follows `Book.swift`, `BookHandlers.swift` and `ReadyMadePages.swift`, and CI compares the two.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const SITE = "https://bowlandpage.com";
const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const content = (path) => JSON.parse(read(`../content/${path}`));
function write(path, text) {
  const file = fileURLToPath(new URL(`dist/${path}`, import.meta.url));
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, text);
}

// MARK: The book

const badges = content("badges/badges.json").filter(({ kind }) => kind === "knowledge");
const folders = readdirSync(new URL("../content/sections", import.meta.url));
const lessons = new Map();
const chapters = content("chapters.json").map(({ page, opening, closing, bowl, figure }) => {
  // A folder starts with the number of its chapter: `0-whats-on-the-plate`.
  const folder = folders.find((name) => name.startsWith(`${page}-`));
  const own = badges.filter((badge) => badge.page === page);
  for (const { id, name } of own) lessons.set(id, { id, name, page, ...content(`sections/${folder}/${id}.json`) });
  return {
    number: page,
    name: own[0].pageName,
    opening: opening.example,
    closing,
    sections: own.map(({ id, name }) => ({ id, name })),
    bowl,
    figure,
  };
});

/** In alphabetical order, so the place of a choice gives nothing away. */
const choicesOf = ({ answer, others = [] }) => {
  const small = (word) => word.toLowerCase();
  return [answer, ...others].sort((a, b) => (small(a) < small(b) ? -1 : small(a) > small(b) ? 1 : 0));
};
/** The others open what someone wrote, and there is no diary. */
const opensSomething = ({ says, table, leadsTo, page }) => says ?? table ?? leadsTo ?? page;

/** As readers get it. It never says which choice is right. */
const section = ({ id, page, name, example, question, margin, ...lesson }) => ({
  id,
  chapter: page,
  name,
  summary: lesson.summary,
  text: example,
  mats: (lesson.mats ?? []).map(({ name, share, beside, holds }) => ({
    name,
    share,
    beside,
    holds: holds.map(({ word, picture, says, practice }) => ({ word, picture, says, practice })),
  })),
  crowd: lesson.crowd?.map(({ count, word, says }) => ({ count, word, says })),
  tryIt: lesson.tryIt,
  rubOff: lesson.rubOff,
  words: (lesson.words ?? [])
    .filter(opensSomething)
    .map(({ word, says, table, leadsTo, page }) => ({ word, says, table, leadsTo, page })),
  question: question.example.text,
  choices: choicesOf(question.example).map((word) => ({ word, picture: question.example.pictures?.[word] })),
  card: lesson.card,
  // The others are about days they wrote on.
  margin: margin?.when === "Once the badge is coloured in" ? margin.text : undefined,
  sources: lesson.sources,
});

const replies = ({ question: { example: question }, example, sources }) =>
  Object.fromEntries(
    choicesOf(question).map((choice) => [
      choice,
      choice === question.answer ? { right: true, lesson: example, sources } : { right: false, hint: question.hint },
    ]),
  );

const foods = content("food-facts/food-facts.json")
  .map(({ id, name, fact, source }) => ({
    id,
    name,
    fact,
    source,
    // Where it stands on a mat, in the order of the book.
    sections: [...lessons.values()]
      .filter(({ mats = [] }) => mats.some(({ holds }) => holds.some(({ picture }) => picture === id)))
      .map(({ id }) => id),
  }))
  .sort((a, b) => (a.name < b.name ? -1 : 1));

const json = (path, value) => write(`book/${path}.json`, JSON.stringify(value));
json("chapters", chapters);
json("foods", foods);
// The others need a diary.
json(
  "hidden",
  content("badges/badges.json")
    .filter(({ id }) => id === "page-turned" || id === "the-last-page")
    .map(({ id, name, why }) => ({ id, name, why })),
);
for (const [id, lesson] of lessons) {
  const { lines, drawn = [] } = lesson.animation;
  json(`sections/${id}`, section(lesson));
  json(`animations/${id}`, { spoken: lines.map(({ text }) => text), written: drawn });
  json(`answers/${id}`, replies(lesson));
}

// MARK: The pages

const escaped = (text) =>
  text.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;");
const linkTo = ({ id, name }) => `<a href="/almanac/${id}">${escaped(name)}</a>`;
const linksTo = (sources) =>
  sources.map(({ name, url }) => `<a href="${escaped(url)}">${escaped(name)}</a>`).join(" · ");
const wayHome = '<p><a href="/">Bowl &amp; Page</a></p>';
const underneath = `<p>General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.</p>
<p><a href="/privacy">Privacy policy</a></p>`;

/** A word that leads to one other page is a link, as in the book. */
function textWithLinks({ example, words = [] }) {
  const text = example.join(" ");
  const places = words
    .map(({ word, leadsTo, page }) => ({
      word,
      start: text.indexOf(word),
      address: leadsTo?.length === 1 ? `/almanac/${leadsTo[0]}` : page,
    }))
    .filter(({ start, address }) => start >= 0 && address)
    .sort((a, b) => a.start - b.start);
  let html = "";
  let end = 0;
  for (const { word, start, address } of places) {
    if (start < end) continue;
    html += `${escaped(text.slice(end, start))}<a href="${escaped(address)}">${escaped(word)}</a>`;
    end = start + word.length;
  }
  return html + escaped(text.slice(end));
}

/** What the other words open in the book. */
function explanations({ words = [] }) {
  const all = words.flatMap(({ word, says, table = [] }) =>
    says ? [[word, says]] : table.map(({ words, means }) => [words, `${means}.`]),
  );
  if (all.length === 0) return "";
  return `<dl>\n${all.map(([word, says]) => `<dt>${escaped(word)}</dt>\n<dd>${escaped(says)}</dd>\n`).join("")}</dl>\n`;
}

const cardOf = ({ card }) =>
  card
    ? `<h2>${escaped(card.title)}</h2>
<p>${escaped(card.text.join(" "))}</p>
<p>Sources: ${linksTo(card.sources)}</p>\n`
    : "";

const home = {
  address: "/",
  words: `<p>Bowl &amp; Page</p>
<h1>Every bowl has a page</h1>
<p>A small book that explains what’s on your plate.</p>
<p>The table needs JavaScript. You can read the Food Almanac without it.</p>
<h2>Food Almanac</h2>
${chapters
  .map(({ name, sections }) => {
    const lines = sections.map((one) => `<li>${linkTo(one)}: ${escaped(lessons.get(one.id).summary)}</li>`);
    return `<h3>${escaped(name)}</h3>\n<ul>\n${lines.join("\n")}\n</ul>`;
  })
  .join("\n")}
${underneath}`,
};

const sectionPage = (lesson) => {
  const { id, name, summary, page } = lesson;
  const chapter = chapters.find(({ number }) => number === page);
  // `badge-pictures.js` makes these.
  const picture = `/badges/outline/${id}.png`;
  return {
    address: `/almanac/${id}`,
    title: name,
    line: summary,
    picture,
    width: 512,
    height: 512,
    words: `${wayHome}
<h1>${escaped(name)}</h1>
<p>${escaped(summary)}</p>
<img src="${picture}" alt="" width="160" height="160" loading="lazy" />
<p>${textWithLinks(lesson)}</p>
${explanations(lesson)}${cardOf(lesson)}<p>Sources: ${linksTo(lesson.sources)}</p>
<p>The question on this page needs JavaScript.</p>
<h2>${escaped(chapter.name)}</h2>
<ul>
${chapter.sections
  .filter((other) => other.id !== id)
  .map((other) => `<li>${linkTo(other)}</li>`)
  .join("\n")}
</ul>
${underneath}`,
  };
};

const privacy = {
  address: "/privacy",
  title: "Privacy policy",
  words: `${wayHome}\n<h1>Privacy policy</h1>\n${read("../content/pages/privacy-of-the-book.html")}`,
};

/** What a chat app shows of a link, and what the browser's tab says. The home page has its own in `index.html`. */
const preview = ({
  address, title, line = "Every bowl has a page", picture = "/preview.jpg", width = 1200, height = 630,
}) => `<title>${escaped(title)} – Bowl &amp; Page</title>
<meta name="description" content="${escaped(line)}" />
<meta property="og:type" content="website" />
<meta property="og:site_name" content="Bowl &amp; Page" />
<meta property="og:title" content="${escaped(title)}" />
<meta property="og:description" content="${escaped(line)}" />
<meta property="og:url" content="${SITE}${address}" />
<meta property="og:image" content="${SITE}${picture}" />
<meta property="og:image:width" content="${width}" />
<meta property="og:image:height" content="${height}" />
<meta name="twitter:card" content="${width > height ? "summary_large_image" : "summary"}" />`;

// A server says these in its headers, and here nobody can set any. Search engines stay out until task 7.9.
const rules = `<meta http-equiv="Content-Security-Policy" content="default-src 'self'; base-uri 'none'; form-action 'self'; object-src 'none'" />
    <meta name="robots" content="noindex" />`;

/** Writes between two comments of `index.html`, such as `<!-- words -->` and `<!-- /words -->`. */
function between(mark, html, page) {
  const [start, end] = [`<!-- ${mark} -->`, `<!-- /${mark} -->`];
  const [before, rest] = page.split(start);
  const after = rest?.split(end)[1];
  if (after === undefined) throw new Error(`index.html has no ${start}`);
  return `${before}${start}\n${html}\n${end}${after}`;
}

const built = read("dist/index.html")
  .replace('<meta charset="utf-8" />', (first) => `${first}\n    ${rules}`)
  .replace("A food diary that explains", "A small book that explains");
if (!built.includes("noindex")) throw new Error("index.html doesn’t start as expected");
if (!built.includes("A small book that explains")) throw new Error("index.html describes the site in other words");
const pages = [home, ...[...lessons.values()].map(sectionPage), privacy];
for (const page of pages) {
  const html = page.title ? between("preview", preview(page), built) : built;
  // "/almanac/iron" is a folder with this file in it, so the address needs no ".html".
  const words = `<main class="ready-made">\n${page.words}\n</main>`;
  write(`${page.address.slice(1)}/index.html`, between("words", words, html));
}
write(
  "sitemap.xml",
  `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${pages.map(({ address }) => `  <url><loc>${SITE}${address}</loc></url>`).join("\n")}
</urlset>
`,
);
console.log(`Wrote ${lessons.size} sections and ${pages.length} pages`);
