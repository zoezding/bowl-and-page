import { Component, createRef, type ReactNode } from "react";
import { drawingOf } from "../badges/drawings";
import styles from "./Almanac.module.css";
import type { Chapter } from "./book";
import { copyOf, turnPaper, type Copy } from "./turning";

interface Props {
  /** Which part of the book is open: 0 is the cover, 1 to 6 are the chapters, 7 is the back. */
  part: number;
  chapters: Chapter[];
  stickers: Record<string, string>;
  children: ReactNode;
}

/**
 * Holds the page, and turns the paper when another part of the book opens.
 *
 * This is the one class in the page, because only a class can look at the old page
 * right before React takes it away.
 */
export class TurningPage extends Component<Props> {
  private readonly stage = createRef<HTMLDivElement>();
  private stop = () => {};

  private page() {
    return this.stage.current!.querySelector("main")!;
  }

  override getSnapshotBeforeUpdate(before: Props): Copy | null {
    if (before.part === this.props.part) return null;
    this.stop();
    return copyOf(this.page());
  }

  override componentDidUpdate(before: Props, _: unknown, copy: Copy | null) {
    if (!copy) return;
    this.stop = turnPaper({
      stage: this.stage.current!,
      page: this.page(),
      from: { part: before.part, copy },
      to: this.props.part,
      passing: (part) => this.passing(part),
    });
  }

  override componentWillUnmount() {
    this.stop();
  }

  /** A chapter that only goes by: its colour, its name and its badges. */
  private passing(part: number) {
    const chapter = this.props.chapters[part - 1]!;
    const paper = document.createElement("div");
    paper.className = styles.passing!;
    paper.style.background = `var(--fold-${part})`;
    if (part === 6) paper.style.color = "var(--paper)";
    const name = document.createElement("p");
    name.textContent = chapter.name;
    const badges = document.createElement("div");
    for (const { id } of chapter.sections) {
      const badge = document.createElement("img");
      badge.src = drawingOf(id, this.props.stickers[id] ? "colour" : "outline")!;
      badges.append(badge);
    }
    paper.append(name, badges);
    return paper;
  }

  override render() {
    return (
      <div ref={this.stage} className={styles.turning}>
        {this.props.children}
      </div>
    );
  }
}
