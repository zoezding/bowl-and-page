import { drawingOf } from "../badges/drawings";
import styles from "./Almanac.module.css";
import type { Chapter } from "./book";

/** A chapter that only goes by while the paper turns: its colour, its name and its badges. */
export function passingChapter({ number, name, sections }: Chapter, stickers: Record<string, string>) {
  const paper = document.createElement("div");
  paper.className = styles.passing!;
  paper.style.background = `var(--fold-${number + 1})`;
  if (number === 5) paper.style.color = "var(--paper)";
  const title = document.createElement("p");
  title.textContent = name;
  const badges = document.createElement("div");
  for (const { id } of sections) {
    const badge = document.createElement("img");
    badge.src = drawingOf(id, stickers[id] ? "colour" : "outline")!;
    badges.append(badge);
  }
  paper.append(title, badges);
  return paper;
}
