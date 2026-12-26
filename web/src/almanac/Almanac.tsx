import { useEffect } from "react";
import { Link, Navigate, useLocation, useNavigationType, useParams } from "react-router";
import styles from "./Almanac.module.css";
import { readAhead, useChapter } from "./book";
import { ChapterPage } from "./ChapterPage";
import { Failed, Paper } from "./Paper";
import { SectionPage } from "./SectionPage";

/** The Food Almanac. It has one chapter for now. */
export function Almanac() {
  const { section } = useParams();
  const { page: chapter, hasFailed, tryAgain } = useChapter(0);
  const { pathname } = useLocation();
  const howWeCame = useNavigationType();

  // A new page starts at its top. Going back, the browser knows where they were.
  useEffect(() => {
    if (howWeCame !== "POP") scrollTo(0, 0);
  }, [pathname, howWeCame]);

  useEffect(() => {
    if (chapter) readAhead(chapter);
  }, [chapter]);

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

      {!chapter ? (
        <main className={styles.book}>
          <Paper />
          {hasFailed && <Failed tryAgain={tryAgain} />}
        </main>
      ) : !section ? (
        <ChapterPage chapter={chapter} />
      ) : chapter.sections.some(({ id }) => id === section) ? (
        <SectionPage key={section} chapter={chapter} id={section} />
      ) : (
        <Navigate to="/almanac" replace />
      )}

      <footer className={styles.note}>
        General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
      </footer>
      <div className={styles.light} aria-hidden="true" />
    </div>
  );
}
