import { useEffect } from "react";
import { Navigate, useLocation, useMatch, useNavigationType } from "react-router";
import { useSession } from "../api/session";
import { Top } from "../frame/Top";
import styles from "./Almanac.module.css";
import { readAhead, readBackAhead, useChapters, type Chapter } from "./book";
import { ChapterPage } from "./ChapterPage";
import { Contents, ContentsBar } from "./Contents";
import { Cover } from "./Cover";
import { Foods } from "./Foods";
import { Failed, Paper } from "./Paper";
import { SectionPage } from "./SectionPage";
import { useStickers } from "./stickers";
import { TurningPage } from "./TurningPage";

/** Someone without a single sticker starts at the first chapter, and everyone else at the cover. */
function useIsCover() {
  const hasStickers = Object.keys(useStickers()).length > 0;
  const isStart = useMatch("/almanac") !== null;
  return useMatch("/almanac/cover") !== null || (isStart && hasStickers);
}

/** The Food Almanac: a cover, six chapters, Foods, A to Z at the back, and the contents beside every page. */
export function Almanac() {
  const { page: chapters, hasFailed, tryAgain } = useChapters();
  const { pathname } = useLocation();
  const howWeCame = useNavigationType();

  // A new page starts at its top. Going back, the browser knows where they were.
  useEffect(() => {
    if (howWeCame === "PUSH") scrollTo(0, 0);
  }, [pathname, howWeCame]);

  return (
    <div className={styles.desk}>
      <Top />

      {chapters ? (
        <Book chapters={chapters} />
      ) : (
        <main className={styles.book}>
          <Paper />
          {hasFailed && <Failed tryAgain={tryAgain} />}
        </main>
      )}

      <footer className={styles.note}>
        <p>General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.</p>
      </footer>
      <div className={styles.light} aria-hidden="true" />
    </div>
  );
}

/** The page at this address, and the contents. */
function Book({ chapters }: { chapters: Chapter[] }) {
  const stickers = useStickers();
  const { data: session } = useSession();
  // For someone with a seat, they are open already.
  const isLater = !session?.canSignIn || session.who === "stranger" || session.who === "taken";
  const isStart = useMatch("/almanac") !== null;
  const isCover = useIsCover();
  const isBack = useMatch("/almanac/foods/*") !== null;
  const chapterMatch = useMatch("/almanac/chapters/:number");
  const id = useMatch("/almanac/:section")?.params.section;
  const chapter = id
    ? chapters.find(({ sections }) => sections.some((section) => section.id === id))
    : chapters[isStart ? 0 : Number(chapterMatch?.params.number) - 1];

  useEffect(() => {
    if (chapter) readAhead(chapter);
  }, [chapter]);
  useEffect(() => void readBackAhead(), []);

  if (!isCover && !isBack && !chapter) return <Navigate to="/almanac" replace />;
  const open = isCover ? "cover" : isBack ? "foods" : chapter!.number;
  const part = open === "cover" ? 0 : open === "foods" ? chapters.length + 1 : open + 1;
  return (
    <>
      <ContentsBar chapters={chapters} open={open} section={id} />
      <TurningPage part={part} chapters={chapters} stickers={stickers}>
        {open === "cover" ? (
          <Cover chapters={chapters} />
        ) : open === "foods" ? (
          <Foods chapters={chapters} />
        ) : id ? (
          <SectionPage key={id} chapters={chapters} chapter={chapter!} id={id} />
        ) : (
          <ChapterPage
            key={open}
            chapter={chapter!}
            following={chapters[open + 1]}
            names={new Map(chapters.flatMap(({ sections }) => sections.map(({ id, name }) => [id, name])))}
          />
        )}
      </TurningPage>
      {isCover && Object.keys(stickers).length > 0 && (
        <p className={styles.keep}>Your stickers stay in this browser.{isLater && " Sign-ups open later."}</p>
      )}
      <Contents chapters={chapters} open={open} section={id} />
    </>
  );
}
