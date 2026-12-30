import { Fragment, useEffect, useRef, useState, type CSSProperties } from "react";
import { Link, Navigate, useMatch, useNavigate } from "react-router";
import { isOnlyTheBook } from "../api/onlyTheBook";
import { FAILED } from "../api/server";
import { useSession } from "../api/session";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { pictureOf, widthOf } from "../pictures";
import styles from "./Almanac.module.css";
import { addressOfFood, addressOfSection, type Chapter, type Food } from "./book";
import { Paper } from "./Paper";
import { shelfFor } from "./shelf";
import { useBadges, useDaysWith, useLeaveOut, useStickers } from "./stickers";
import { shortDay } from "./where";

/** This many sections show their names. The others are only their badges. */
const NAMED = 3;
/** On a computer, as long as they fit in three rows. More than that stand closer together. */
const IN_A_ROW = 8;

/** Keeps the last two words together: “Beans / and lentils”, and “Leafy greens” on one line. */
const inTwoLines = (name: string) => name.replace(/ (?=\S+$)/, "\u00a0");

/** The back of the book: the foods they wrote, and with one tap all 36, in alphabetical order. */
export function Foods({ chapters, foods }: { chapters: Chapter[]; foods: Food[] }) {
  const heading = useHeading("Foods, A to Z");
  const navigate = useNavigate();
  const stickers = useStickers();
  const isStopped = useBadges().data?.stopped === true;
  const [wantsAll, setWantsAll] = useState(false);
  const id = useMatch("/almanac/foods/:id")?.params.id;
  const { food, isMine, hasTwoLists, showsMine, shown } = shelfFor(foods, stickers, { id, wantsAll, isStopped });
  const shelf = useRef<HTMLElement>(null);
  const about = useRef<HTMLDivElement>(null);

  // On a phone the words are below the shelf.
  useEffect(() => {
    if (id) about.current?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [id]);

  const showTheOthers = () => {
    setWantsAll(showsMine);
    if (!showsMine && !isMine) navigate("/almanac/foods", { replace: true, preventScrollReset: true });
    shelf.current?.scrollIntoView({ block: "start", behavior: "smooth" });
  };

  if (!food) return <Navigate to="/almanac/foods" replace />;
  return (
    <main className={styles.book} data-back="true">
      <Paper />
      <div className={styles.head} data-opening="true">
        <h1 ref={heading} tabIndex={-1}>
          Foods, A to Z
        </h1>
      </div>
      <nav
        ref={shelf}
        className={styles.foods}
        aria-label="Foods"
        data-close-up={shown.length <= 3 * IN_A_ROW}
        style={{ "--rows": Math.ceil(shown.length / IN_A_ROW) } as CSSProperties}
      >
        {shown.map(({ id, name }) => (
          <Link
            key={id}
            to={addressOfFood(id)}
            replace
            preventScrollReset
            aria-current={id === food.id ? "true" : undefined}
            data-coloured={stickers[id] !== undefined}
          >
            <img src={pictureOf(id)} alt="" style={{ "--width": widthOf(id) } as CSSProperties} />
            <span>{inTwoLines(name)}</span>
          </Link>
        ))}
      </nav>
      <div ref={about} className={styles.said} aria-live="polite">
        <h2 className={styles.foodName}>{food.name}</h2>
        <p className={styles.text}>{food.fact}</p>
        {food.source && (
          <p className={styles.slipSources}>
            Source:{" "}
            <a href={food.source.url} target="_blank" rel="noreferrer">
              {food.source.name}
            </a>
          </p>
        )}
        {isMine ? <Days food={food.id} /> : !isOnlyTheBook && !isStopped && <NotYet key={food.id} food={food.id} />}
      </div>
      {hasTwoLists && (
        <button type="button" className={`${styles.quiet} ${styles.others}`} onClick={showTheOthers}>
          {showsMine ? `${foods.length - shown.length} more you haven’t written yet` : "Only mine"}
        </button>
      )}
      <div className={styles.side}>
        <ReadMore food={food} chapters={chapters} />
      </div>
    </main>
  );
}

/** The latest days with a food they wrote, in their own words. */
function Days({ food }: { food: string }) {
  const { data: days = [] } = useDaysWith(food);
  if (days.length === 0) return null;
  return (
    <dl className={styles.days}>
      {days.map(({ date, words }, index) => (
        <Fragment key={index}>
          <dt>{shortDay(date)}</dt>
          <dd>{words}</dd>
        </Fragment>
      ))}
    </dl>
  );
}

/** A food without its colour. Whoever is signed in can say that they don't eat it. */
function NotYet({ food }: { food: string }) {
  const isLeftOut = useBadges().data?.leftOut.includes(food) ?? false;
  const isMember = useSession().data?.who === "member";
  const leaveOut = useLeaveOut();
  const [hasFailed, setFailed] = useState(false);
  const change = () => leaveOut(food, !isLeftOut).then(() => setFailed(false), () => setFailed(true));
  return (
    <>
      <div className={styles.notYet}>
        <p>
          {isLeftOut
            ? "Left out. The list is complete without it."
            : "A food gets its colour the first time you write it."}
        </p>
        {isMember && (
          <button type="button" className={isLeftOut ? styles.quiet : styles.outlined} onClick={change}>
            {isLeftOut ? "Put it back" : "I don’t eat this"}
          </button>
        )}
      </div>
      {hasFailed && <p>{FAILED}</p>}
    </>
  );
}

/** The sections a food turns up in, the coloured ones first. */
function ReadMore({ food, chapters }: { food: Food; chapters: Chapter[] }) {
  const stickers = useStickers();
  if (food.sections.length === 0) return null;
  const names = new Map(
    chapters.flatMap(({ sections }) => sections.map(({ id, name }) => [id, name])),
  );
  const inOrder = [
    ...food.sections.filter((id) => stickers[id]),
    ...food.sections.filter((id) => !stickers[id]),
  ];
  return (
    <div className={styles.leads}>
      <p>
        <strong>Read more in</strong>
      </p>
      {inOrder.map((id, index) => (
        <Link key={id} to={addressOfSection(id)} title={names.get(id)} aria-label={names.get(id)}>
          <img src={drawingOf(id, stickers[id] ? "colour" : "outline")} alt="" />
          {index < NAMED && <span>{names.get(id)}</span>}
        </Link>
      ))}
    </div>
  );
}
