import type { CSSProperties } from "react";
import { Link } from "react-router";
import { drawingOf } from "../badges/drawings";
import styles from "./Almanac.module.css";
import { addressOfChapter, type Chapter } from "./book";
import { useStickers } from "./stickers";

/** The other chapters, as the folds of the paper under this page. */
export function Folds({ chapters, open }: { chapters: Chapter[]; open: number }) {
  const stickers = useStickers();
  return (
    <nav className={styles.folds} aria-label="Chapters">
      {chapters.map(({ number, name, sections }) => {
        // Two badges look out from behind each fold, the coloured ones first.
        const coloured = sections.filter(({ id }) => stickers[id]);
        const inPencil = sections.filter(({ id }) => !stickers[id]);
        return (
          <Link
            key={number}
            to={addressOfChapter(number)}
            aria-current={number === open ? "true" : undefined}
            style={{ "--paper-of-fold": `var(--fold-${number + 1})` } as CSSProperties}
          >
            <span className={styles.peeking} aria-hidden="true">
              {[...coloured, ...inPencil].slice(0, 2).map(({ id }) => (
                <img key={id} src={drawingOf(id, stickers[id] ? "colour" : "outline")} alt="" />
              ))}
            </span>
            <span className={styles.foldFace}>
              <b>{number + 1}</b>
              <span>{name}</span>
            </span>
          </Link>
        );
      })}
    </nav>
  );
}
