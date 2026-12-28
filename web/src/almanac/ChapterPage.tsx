import { useState } from "react";
import { Link } from "react-router";
import { drawingOf } from "../badges/drawings";
import { DateStamp } from "../badges/Badge";
import { useHeading } from "../frame/heading";
import styles from "./Almanac.module.css";
import { Bowl } from "./Bowl";
import { addressOfChapter, addressOfSection, LAST_PAGE, type Chapter } from "./book";
import { ChapterStamp, WayIn } from "./ChapterStamp";
import { Figure } from "./Figure";
import { Paper } from "./Paper";
import { dateOf, today, useStickers, useWaiting } from "./stickers";
import { whereFrom } from "./where";

interface Props {
  chapter: Chapter;
  following?: Chapter;
  /** Every section of the book, by its id. */
  names: Map<string, string>;
}

/** How a chapter opens. Its badges are its contents. */
export function ChapterPage({ chapter, following, names }: Props) {
  const stickers = useStickers();
  const heading = useHeading(chapter.name);
  /** They play with the picture of this chapter. */
  const [isPlaying, setPlaying] = useState<boolean>();
  const play = () => {
    setPlaying(true);
    // On a phone the button is far below the picture.
    window.scrollTo(0, 0);
  };
  const { sections, bowl, figure } = chapter;
  const played = bowl ?? figure;
  const count = sections.filter(({ id }) => stickers[id]).length;
  // The latest one an entry brought, or else the next one in the chapter.
  const waiting = useWaiting().find(({ id }) => sections.some((section) => section.id === id));
  const next = sections.find(({ id }) => (waiting ? id === waiting.id : !stickers[id]));

  return (
    <main className={styles.book} data-playing={isPlaying}>
      <Paper />
      <div className={styles.head} data-opening="true">
        <h1 ref={heading} tabIndex={-1}>
          {chapter.name}
        </h1>
        <p className={styles.summary}>
          {count === 0
            ? `${sections.length} pages to read.`
            : next
              ? `${count} of ${sections.length} coloured in.`
              : `All ${count} coloured in.`}
        </p>
      </div>

      {bowl && isPlaying ? (
        <Bowl bowl={bowl} onClose={() => setPlaying(false)} />
      ) : figure && isPlaying ? (
        <Figure drawn={figure} names={names} onClose={() => setPlaying(false)} />
      ) : (
        <>
          <nav className={styles.shelf} aria-label="Pages of this chapter">
            {sections.map(({ id, name }, index) => {
              const day = stickers[id];
              return (
                <Link key={id} to={addressOfSection(id)}>
                  <b>
                    {chapter.number + 1}.{index + 1}
                  </b>
                  <span className={styles.standing}>
                    <img src={drawingOf(id, day ? "colour" : "outline")} alt="" />
                    {day && <DateStamp date={dateOf(day)} />}
                  </span>
                  {name}
                </Link>
              );
            })}
          </nav>

          <div className={styles.said}>
            <p className={styles.text}>{chapter.opening.join(" ")}</p>
            {played && (
              <div className={styles.more}>
                <button
                  type="button"
                  className={styles.quiet}
                  autoFocus={isPlaying === false}
                  onClick={play}
                >
                  {played.title}
                </button>
              </div>
            )}
          </div>
        </>
      )}
      <div className={styles.side}>
        {next ? (
          <div className={styles.then}>
            <p>
              <strong>
                {waiting ? whereFrom(waiting, today()) : "Next, "}
                {next.name}.
              </strong>
            </p>
            <Link className={styles.main} to={addressOfSection(next.id)}>
              Open that page
            </Link>
          </div>
        ) : (
          <div className={styles.then}>
            {/* The rest of the last chapter's closing is on the last page. */}
            <p>{following ? chapter.closing.join(" ") : chapter.closing[0]}</p>
            <Link
              className={styles.main}
              to={following ? addressOfChapter(following.number) : addressOfSection(LAST_PAGE)}
            >
              {following ? "Next chapter" : "The last page"}
            </Link>
          </div>
        )}
        {!isPlaying && <WayIn chapter={chapter} />}
      </div>
      {!isPlaying && <ChapterStamp chapter={chapter} />}
    </main>
  );
}
