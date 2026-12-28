import { useEffect } from "react";
import { Navigate, useLocation, useMatch, useNavigationType } from "react-router";
import { useSession } from "../api/session";
import { usePageLight } from "../frame/PageLight";
import { Top } from "../frame/Top";
import { forgetPage } from "../signIn/wayBack";
import styles from "./Almanac.module.css";
import { LAST_PAGE, readAhead, useChapters, useFoods, type Chapter, type Food } from "./book";
import { ChallengePage } from "./ChallengePage";
import { ChapterPage } from "./ChapterPage";
import { Contents, ContentsBar } from "./Contents";
import { Cover } from "./Cover";
import { Foods } from "./Foods";
import { UnderTheCover } from "./Keeping";
import { LastPage } from "./LastPage";
import { Failed, Paper } from "./Paper";
import { SectionPage } from "./SectionPage";
import { useBadges, useStickers } from "./stickers";
import { passingChapter } from "./passing";
import { TurningPage } from "../frame/TurningPage";

/** Someone without a single sticker starts at the first chapter, and everyone else at the cover. */
function useIsCover() {
  const hasStickers = Object.keys(useStickers()).length > 0;
  const isStart = useMatch("/almanac") !== null;
  return useMatch("/almanac/cover") !== null || (isStart && hasStickers);
}

/** The Food Almanac: a cover, six chapters, Foods, A to Z at the back, and the contents beside every page. */
export function Almanac() {
  usePageLight();
  const chapters = useChapters();
  // Every page needs them, because the contents show the first two they wrote.
  const foods = useFoods();
  const tryAgain = () => [chapters, foods].forEach((part) => part.hasFailed && part.tryAgain());
  // Whether it opens at the cover, which pages are still in pencil, and who has margins depends on these.
  // Without an answer it opens all the same. `isPending` would be true again with each new try, and close it.
  const badges = useBadges();
  const session = useSession();
  const { pathname } = useLocation();
  const howWeCame = useNavigationType();

  // A new page starts at its top. Going back, the browser knows where they were.
  useEffect(() => {
    if (howWeCame === "PUSH") scrollTo(0, 0);
  }, [pathname, howWeCame]);

  // They are back.
  useEffect(forgetPage, []);

  return (
    <div className={styles.desk}>
      <Top />

      {chapters.page && foods.page && badges.isFetched && session.isFetched ? (
        <Book chapters={chapters.page} foods={foods.page} />
      ) : (
        <main className={styles.book} aria-busy={!chapters.hasFailed && !foods.hasFailed}>
          <Paper />
          {(chapters.hasFailed || foods.hasFailed) && <Failed tryAgain={tryAgain} />}
        </main>
      )}

      <footer className={styles.note}>
        <p>General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.</p>
      </footer>
    </div>
  );
}

/** The page at this address, and the contents. */
function Book({ chapters, foods }: { chapters: Chapter[]; foods: Food[] }) {
  const stickers = useStickers();
  const isStart = useMatch("/almanac") !== null;
  const isCover = useIsCover();
  const isBack = useMatch("/almanac/foods/*") !== null;
  const openingMatch = useMatch("/almanac/chapters/:number");
  const challengeMatch = useMatch("/almanac/chapters/:number/challenge");
  const stampMatch = useMatch("/almanac/chapters/:number/stamp");
  const chapterMatch = openingMatch ?? challengeMatch ?? stampMatch;
  const id = useMatch("/almanac/:section")?.params.section;
  const isEnd = id === LAST_PAGE;
  const chapter = isEnd
    ? chapters.at(-1)
    : id
      ? chapters.find(({ sections }) => sections.some((section) => section.id === id))
      : chapters[isStart ? 0 : Number(chapterMatch?.params.number) - 1];

  useEffect(() => {
    if (chapter) readAhead(chapter);
  }, [chapter]);

  if (!isCover && !isBack && !chapter) return <Navigate to="/almanac" replace />;
  const open = isCover ? "cover" : isBack ? "foods" : chapter!.number;
  const part = open === "cover" ? 0 : open === "foods" ? chapters.length + 1 : open + 1;
  return (
    <>
      <ContentsBar chapters={chapters} foods={foods} open={open} section={id} />
      <TurningPage
        className={styles.turning}
        part={part}
        passing={(part) => passingChapter(chapters[part - 1]!, stickers)}
      >
        {open === "cover" ? (
          <Cover chapters={chapters} foods={foods} />
        ) : open === "foods" ? (
          <Foods chapters={chapters} foods={foods} />
        ) : isEnd ? (
          <LastPage closing={chapter!.closing} />
        ) : id ? (
          <SectionPage key={id} chapters={chapters} chapter={chapter!} id={id} />
        ) : challengeMatch || stampMatch ? (
          <ChallengePage key={chapterMatch!.pathname} chapter={chapter!} isWaiting={stampMatch !== null} />
        ) : (
          <ChapterPage
            key={open}
            chapter={chapter!}
            following={chapters[open + 1]}
            names={new Map(chapters.flatMap(({ sections }) => sections.map(({ id, name }) => [id, name])))}
          />
        )}
      </TurningPage>
      {isCover && Object.keys(stickers).length > 0 && <UnderTheCover />}
      <Contents chapters={chapters} foods={foods} open={open} section={id} />
    </>
  );
}
