import type { CSSProperties } from "react";
import { Link } from "react-router";
import { drawingOf } from "../badges/drawings";
import styles from "./Almanac.module.css";
import { addressOfChapter, type Chapter } from "./book";
import { useStickers } from "./stickers";

/** The other parts of the book, as the folds of the paper under this page. */
export function Folds({ chapters, open }: { chapters: Chapter[]; open: number | "cover" | "foods" }) {
  const stickers = useStickers();
  return (
    <nav className={styles.folds} aria-label="Parts of the book">
      <Fold
        to="/almanac/cover"
        name="Cover"
        paper="var(--cover)"
        isOpen={open === "cover"}
        // The latest two.
        badges={Object.keys(stickers).slice(-2).reverse()}
      />
      {chapters.map(({ number, name, sections }) => {
        const ids = sections.map(({ id }) => id);
        return (
          <Fold
            key={number}
            to={addressOfChapter(number)}
            number={number + 1}
            name={name}
            paper={`var(--fold-${number + 1})`}
            isOpen={number === open}
            // The coloured ones first.
            badges={[...ids.filter((id) => stickers[id]), ...ids.filter((id) => !stickers[id])]}
          />
        );
      })}
      <Fold
        to="/almanac/foods"
        name="Foods, A to Z"
        paper="var(--fold-7)"
        isOpen={open === "foods"}
        // The foods they wrote, once there is a diary.
        badges={[]}
      />
    </nav>
  );
}

interface FoldProps {
  to: string;
  number?: number;
  name: string;
  /** Its colour. */
  paper: string;
  isOpen: boolean;
  /** Two of them look out from behind the fold. */
  badges: string[];
}

function Fold({ to, number, name, paper, isOpen, badges }: FoldProps) {
  const stickers = useStickers();
  return (
    <Link
      to={to}
      aria-current={isOpen ? "true" : undefined}
      style={{ "--paper-of-fold": paper } as CSSProperties}
    >
      <span className={styles.peeking} aria-hidden="true">
        {badges.slice(0, 2).map((id) => (
          <img key={id} src={drawingOf(id, stickers[id] ? "colour" : "outline")} alt="" />
        ))}
        {badges.length === 0 && <span className={styles.ring} />}
      </span>
      <span className={styles.foldFace}>
        {number && <b>{number}</b>}
        <span>{name}</span>
      </span>
    </Link>
  );
}
