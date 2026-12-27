import { useEffect, useRef, type CSSProperties } from "react";
import { Link, Navigate, useMatch } from "react-router";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { pictureOf, widthOf } from "../pictures";
import styles from "./Almanac.module.css";
import { addressOfSection, useFoods, type Chapter, type Food } from "./book";
import { Failed, Paper } from "./Paper";
import { useStickers } from "./stickers";

/** This many sections show their names. The others are only their badges. */
const NAMED = 3;

/** Keeps the last two words together: “Beans / and lentils”, and “Leafy greens” on one line. */
const inTwoLines = (name: string) => name.replace(/ (?=\S+$)/, "\u00a0");

/** The back of the book: 36 foods in alphabetical order. */
export function Foods({ chapters }: { chapters: Chapter[] }) {
  const { page: foods, hasFailed, tryAgain } = useFoods();
  const heading = useHeading("Foods, A to Z");
  const id = useMatch("/almanac/foods/:id")?.params.id;
  const food = id ? foods?.find((food) => food.id === id) : foods?.[0];
  const about = useRef<HTMLDivElement>(null);

  // On a phone the words are below all 36 of them.
  useEffect(() => {
    if (id && food) about.current?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [id, food]);

  if (foods && !food) return <Navigate to="/almanac/foods" replace />;
  return (
    <main className={styles.book} data-back="true">
      <Paper />
      <div className={styles.head} data-opening="true">
        <h1 ref={heading} tabIndex={-1}>
          Foods, A to Z
        </h1>
      </div>
      {hasFailed && <Failed tryAgain={tryAgain} />}
      {foods && food && (
        <>
          <nav className={styles.foods} aria-label="Foods">
            {foods.map(({ id, name }) => (
              <Link
                key={id}
                to={`/almanac/foods/${id}`}
                replace
                preventScrollReset
                aria-current={id === food.id ? "true" : undefined}
              >
                <img src={pictureOf(id)} alt="" style={{ "--width": widthOf(id) } as CSSProperties} />
                <span>{inTwoLines(name)}</span>
              </Link>
            ))}
          </nav>
          <div ref={about} className={styles.said} aria-live="polite">
            <h2 className={styles.foodName}>{food.name}</h2>
            <p className={styles.text}>{food.fact}</p>
            <p className={styles.how}>A food gets its colour the first time you write it.</p>
            {food.source && (
              <p className={styles.slipSources}>
                Source:{" "}
                <a href={food.source.url} target="_blank" rel="noreferrer">
                  {food.source.name}
                </a>
              </p>
            )}
          </div>
          <div className={styles.side}>
            <ReadMore food={food} chapters={chapters} />
          </div>
        </>
      )}
    </main>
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
