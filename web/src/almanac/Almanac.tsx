import { useEffect } from "react";
import { Link, Navigate, useLocation, useMatch, useNavigationType } from "react-router";
import styles from "./Almanac.module.css";
import { readAhead, useChapters, type Chapter } from "./book";
import { ChapterPage } from "./ChapterPage";
import { Cover } from "./Cover";
import { Folds } from "./Folds";
import { Failed, Paper } from "./Paper";
import { SectionPage } from "./SectionPage";
import { useStickers } from "./stickers";

/** The Food Almanac: a cover, six chapters, and the folds under each page that lead to the others. */
export function Almanac() {
  const { page: chapters, hasFailed, tryAgain } = useChapters();
  const { pathname } = useLocation();
  const howWeCame = useNavigationType();

  // A new page starts at its top. Going back, the browser knows where they were.
  useEffect(() => {
    if (howWeCame !== "POP") scrollTo(0, 0);
  }, [pathname, howWeCame]);

  return (
    <div className={styles.desk}>
      <header className={styles.site}>
        <Link className={styles.name} to="/">
          Bowl &amp; Page
        </Link>
        <nav aria-label="Pages">
          <Link className={styles.tab} to="/almanac" aria-current="page">
            Almanac
          </Link>
        </nav>
      </header>

      {chapters ? (
        <Book chapters={chapters} />
      ) : (
        <main className={styles.book}>
          <Paper />
          {hasFailed && <Failed tryAgain={tryAgain} />}
        </main>
      )}

      <footer className={styles.note}>
        General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
      </footer>
      <div className={styles.light} aria-hidden="true" />
    </div>
  );
}

/** The page at this address, and the folds under it. */
function Book({ chapters }: { chapters: Chapter[] }) {
  // Someone without a single sticker starts at the first chapter, and everyone else at the cover.
  const isStart = useMatch("/almanac") !== null;
  const hasStickers = Object.keys(useStickers()).length > 0;
  const isCover = useMatch("/almanac/cover") !== null || (isStart && hasStickers);
  const chapterMatch = useMatch("/almanac/chapters/:number");
  const id = useMatch("/almanac/:section")?.params.section;
  const chapter = id
    ? chapters.find(({ sections }) => sections.some((section) => section.id === id))
    : chapters[isStart ? 0 : Number(chapterMatch?.params.number) - 1];

  useEffect(() => {
    if (chapter) readAhead(chapter);
  }, [chapter]);

  if (isCover) {
    return (
      <>
        <Cover chapters={chapters} />
        <Folds chapters={chapters} open="cover" />
      </>
    );
  }
  if (!chapter) return <Navigate to="/almanac" replace />;
  return (
    <>
      {id ? (
        <SectionPage key={id} chapters={chapters} chapter={chapter} id={id} />
      ) : (
        <ChapterPage
          key={chapter.number}
          chapter={chapter}
          following={chapters[chapter.number + 1]}
        />
      )}
      <Folds chapters={chapters} open={chapter.number} />
    </>
  );
}
