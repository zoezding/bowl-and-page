import { useEffect, useRef, useState, type CSSProperties } from "react";
import { Link, useLocation } from "react-router";
import { drawingOf } from "../badges/drawings";
import { addressOfChapter, addressOfSection, LAST_PAGE, type Chapter, type Food } from "./book";
import styles from "./Contents.module.css";
import { useFlying } from "./flight";
import { useStickers } from "./stickers";

interface Props {
  chapters: Chapter[];
  foods: Food[];
  open: number | "cover" | "foods";
  /** The section that is open, by its id. */
  section?: string;
}

/**
 * The whole book as one folded strip of paper: the cover on top, then the chapters,
 * and Foods, A to Z. The open chapter unfolds, and its pages lie right under its name.
 */
export function Contents({ chapters, foods, open, section }: Props) {
  const flying = useFlying();
  // The badge that is still on its way here isn't in the contents yet.
  const coloured = Object.keys(useStickers()).filter((id) => id !== flying);
  return (
    <nav className={styles.contents} aria-label="Contents">
      <Fold
        to="/almanac/cover"
        name="Food Almanac"
        says="Cover"
        paper="var(--cover)"
        isHere={open === "cover"}
        // The latest two.
        badges={coloured.slice(-2).reverse()}
      />
      {chapters.map((chapter) => (
        <Fold
          key={chapter.number}
          to={addressOfChapter(chapter.number)}
          number={chapter.number + 1}
          name={chapter.name}
          paper={`var(--fold-${chapter.number + 1})`}
          isHere={chapter.number === open && !section}
          isOpen={chapter.number === open}
          chapter={chapter}
          section={section}
          isLast={chapter === chapters.at(-1)}
          badges={chapter.sections.map(({ id }) => id).filter((id) => coloured.includes(id))}
        />
      ))}
      <Fold
        to="/almanac/foods"
        name="Foods, A to Z"
        paper="var(--fold-7)"
        isHere={open === "foods"}
        // The first two they wrote.
        badges={coloured.filter((id) => foods.some((food) => food.id === id))}
      />
    </nav>
  );
}

interface FoldProps {
  to: string;
  number?: number;
  name: string;
  /** What a screen reader calls it, when that isn't its name. */
  says?: string;
  /** Its colour. */
  paper: string;
  /** This is the page they are on. */
  isHere: boolean;
  /** Its pages are unfolded. */
  isOpen?: boolean;
  chapter?: Chapter;
  section?: string;
  /** The last chapter, which has the last page after its own. */
  isLast?: boolean;
  /** The coloured ones. Two of them show, and none once the pages below have their own. */
  badges: string[];
}

function Fold({ to, number, name, says, paper, isHere, isOpen, chapter, section, isLast, badges }: FoldProps) {
  return (
    <div className={styles.fold} data-open={isOpen} style={{ "--paper-of-fold": paper } as CSSProperties}>
      <Link
        className={styles.face}
        to={to}
        aria-label={says}
        aria-current={isHere ? "page" : undefined}
      >
        {number && <b>{number}</b>}
        <span>{name}</span>
        <span className={styles.stickers} aria-hidden="true">
          {badges.slice(0, 2).map((id) => (
            <img key={id} src={drawingOf(id, "colour")} alt="" />
          ))}
        </span>
      </Link>
      {chapter && <Pages chapter={chapter} section={section} isLast={isLast} coloured={badges} isOpen={isOpen} />}
    </div>
  );
}

interface PagesProps {
  chapter: Chapter;
  section?: string;
  isLast?: boolean;
  coloured: string[];
  isOpen?: boolean;
}

/** The pages of a chapter. Folded up they are still there, so they can fold back when another one opens. */
function Pages({ chapter, section, isLast, coloured, isOpen = false }: PagesProps) {
  const isEnd = section === LAST_PAGE && isLast;
  const here = isEnd ? chapter.sections.length : chapter.sections.findIndex(({ id }) => id === section);
  return (
    <div className={styles.pages} inert={!isOpen}>
      {here >= 0 && <span className={styles.here} style={{ "--at": here } as CSSProperties} />}
      <ol>
        {chapter.sections.map(({ id, name }, index) => (
          <li key={id} style={{ "--at": index } as CSSProperties}>
            <Link to={addressOfSection(id)} aria-current={index === here ? "page" : undefined}>
              <b>
                {chapter.number + 1}.{index + 1}
              </b>
              <span>{name}</span>
              <span className={styles.sticker} data-lands={id} aria-hidden="true">
                {coloured.includes(id) && <img src={drawingOf(id, "colour")} alt="" />}
              </span>
            </Link>
          </li>
        ))}
        {isLast && (
          <li style={{ "--at": chapter.sections.length } as CSSProperties}>
            <Link to={addressOfSection(LAST_PAGE)} aria-current={isEnd ? "page" : undefined}>
              <b />
              <span>The last page</span>
            </Link>
          </li>
        )}
      </ol>
    </div>
  );
}

/** On a phone there is no room beside the page. This says which chapter it is, and unfolds the contents over the page. */
export function ContentsBar({ chapters, foods, open, section }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [isUnfolded, setUnfolded] = useState(false);
  const { pathname } = useLocation();
  // Also when they go back in the browser.
  useEffect(() => dialog.current?.close(), [pathname]);

  if (open === "cover") return null;
  const isBack = open === "foods";
  const number = isBack ? 7 : open + 1;
  return (
    <>
      <button
        type="button"
        className={styles.bar}
        style={{ "--paper-of-fold": `var(--fold-${number})` } as CSSProperties}
        data-dark={number > 5}
        aria-haspopup="dialog"
        onClick={() => {
          setUnfolded(true);
          dialog.current?.showModal();
        }}
      >
        {!isBack && <b>{number}</b>}
        <span>{isBack ? "Foods, A to Z" : chapters[open]!.name}</span>
        <span className={styles.unfold}>Contents</span>
      </button>
      <dialog
        ref={dialog}
        className={styles.sheet}
        aria-label="Contents"
        onClose={() => setUnfolded(false)}
        // Any link closes it, the one to the page they are on too.
        onClick={(event) => (event.target as Element).closest("a") && dialog.current?.close()}
      >
        <form method="dialog">
          <strong>Contents</strong>
          <button type="submit">Close</button>
        </form>
        {isUnfolded && <Contents chapters={chapters} foods={foods} open={open} section={section} />}
      </dialog>
    </>
  );
}
