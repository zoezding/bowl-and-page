import { drawingOf } from "../badges/drawings";
import { badgesIn, type Day, inWords } from "./days";
import styles from "./Today.module.css";

/** What the paper of each day looks like, in the order of the folds in `Folds.module.css`. */
const PAPER = ["var(--fold-2)", "var(--fold-3)", "var(--fold-4)", "var(--fold-1)"];

/**
 * A day that only goes by while the paper turns: its name and its last three badges.
 *
 * @param place Where it is in the row of folds, counted from the left.
 */
export function passingDay(day: Day, place: number) {
  const paper = document.createElement("div");
  paper.className = styles.passing!;
  paper.style.background = PAPER[place % PAPER.length]!;
  const name = document.createElement("p");
  name.textContent = inWords(day.date, { weekday: "long" });
  const badges = document.createElement("div");
  for (const { id, coloured } of badgesIn([day]).slice(-3)) {
    const badge = document.createElement("img");
    badge.src = drawingOf(id, coloured ? "colour" : "outline")!;
    badges.append(badge);
  }
  paper.append(name, badges);
  return paper;
}
