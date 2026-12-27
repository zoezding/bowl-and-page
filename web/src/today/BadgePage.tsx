import { Fragment, type Ref, useEffect, useRef } from "react";
import { Link } from "react-router";
import { addressOfSection } from "../almanac/book";
import { dateOf } from "../almanac/stickers";
import type { Schemas } from "../api/server";
import { Badge } from "../badges/Badge";
import { glide } from "../stillness";
import styles from "./Today.module.css";

/** How far a question has come. */
export interface Asked {
  crossedOut: string[];
  hint?: string;
  isSkipped?: boolean;
  /** Its badge is in colour already, and they want to answer once more. */
  isAgain?: boolean;
}

interface Props {
  entry?: Schemas["Entry"];
  asked?: Asked;
  /** On a second phone it can be that the first one has written all three. */
  canWrite: boolean;
  /** The badge is still on its way here. */
  isArriving: boolean;
  /** The pencil is at work. */
  isColouring: boolean;
  /** On a phone this page is below the sentence, so bring it into view when something happens on it. */
  follows: boolean;
  spot: Ref<HTMLDivElement>;
  onAnswer: (choice: string) => void;
  /** Without anything, the question is as it was at first. */
  onAsk: (asked?: Asked) => void;
  onColoured: () => void;
}

/** The right page: what an entry brought. */
export function BadgePage({ entry, asked, canWrite, isArriving, isColouring, follows, spot, ...events }: Props) {
  const page = useRef<HTMLElement>(null);
  const badge = entry?.badge;
  const isAnswered = badge?.coloured !== undefined && !asked?.isAgain;

  useEffect(() => {
    if (follows) page.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [entry?.id, asked, isAnswered, isArriving, follows]);

  return (
    <section ref={page} className={styles.right} aria-label="Badge">
      <div className={styles.wall}>
        <div ref={spot} className={styles.spot}>
          {badge && !isArriving ? (
            <Badge
              key={entry.id}
              id={badge.id}
              name={badge.name}
              coloured={!badge.coloured ? "no" : isColouring ? "now" : "already"}
              date={dateOf(badge.coloured?.date ?? "")}
              onColoured={events.onColoured}
            />
          ) : (
            !isArriving && <div className={styles.ring} />
          )}
        </div>
      </div>
      <div className={styles.butter} data-on={isAnswered} data-slowly={isColouring} />
      <div className={styles.words} aria-live="polite">
        {isArriving ? null : badge ? (
          <Words key={entry.id} badge={badge} {...{ asked, isAnswered, isColouring }} {...events} />
        ) : (
          <NoBadge state={entry?.state} canWrite={canWrite} />
        )}
      </div>
    </section>
  );
}

function NoBadge({ state, canWrite }: { state?: Schemas["Entry"]["state"]; canWrite: boolean }) {
  const almanac = <Link to="/almanac">Food Almanac</Link>;
  if (!state) {
    return (
      <>
        <h2>Nothing here yet</h2>
        <p>
          {canWrite ? "Write a meal or a feeling, and see what it touches. Or read" : "You can read"} a page in the{" "}
          {almanac}.
        </p>
      </>
    );
  }
  if (state === "waiting") {
    return (
      <>
        <h2>Saved</h2>
        <p>Still sorting it out. If it touches a badge, you’ll see it here.</p>
      </>
    );
  }
  return (
    <>
      <h2>Nothing new in this one</h2>
      <p>It’s saved. The {almanac} has more to read.</p>
    </>
  );
}

function Words({ badge, asked, isAnswered, isColouring, onAnswer, onAsk }: {
  badge: Schemas["EntryBadge"];
  isAnswered: boolean;
} & Pick<Props, "asked" | "isColouring" | "onAnswer" | "onAsk">) {
  const name = useRef<HTMLHeadingElement>(null);
  const { crossedOut = [], hint, isSkipped = false, isAgain = false } = asked ?? {};

  // What they pressed is gone then, so the keyboard needs a new place.
  const now = `${isAnswered} ${isSkipped}`;
  const before = useRef(now);
  useEffect(() => {
    if (before.current !== now) name.current?.focus({ preventScroll: true });
    before.current = now;
  }, [now]);

  const heading = (
    <h2 ref={name} tabIndex={-1}>
      {badge.name}
    </h2>
  );
  if (badge.coloured && isAnswered) {
    const { lesson, sources } = badge.coloured;
    return (
      <>
        {heading}
        <div className={isColouring ? styles.afterButter : undefined}>
          <p className={styles.lesson}>{lesson.join(" ")}</p>
          <p className={styles.ways}>
            <Link to={addressOfSection(badge.id)}>Read the page</Link>
            <button type="button" onClick={() => onAsk({ crossedOut: [], isAgain: true })}>
              Answer again
            </button>
          </p>
          <p className={styles.sources}>
            {sources.length === 1 ? "Source: " : "Sources: "}
            {sources.map((source, index) => (
              <Fragment key={source.url}>
                {index > 0 && ", "}
                <a href={source.url} target="_blank" rel="noreferrer">
                  {source.name}
                </a>
              </Fragment>
            ))}
          </p>
        </div>
      </>
    );
  }
  if (isSkipped) {
    return (
      <>
        {heading}
        <p>Still in pencil. Answer it whenever you like.</p>
        <p className={styles.ways}>
          <button type="button" onClick={() => onAsk({ crossedOut, hint })}>
            Answer it now
          </button>
        </p>
      </>
    );
  }

  const [start, end] = badge.question.split("____");
  return (
    <>
      {heading}
      <p>{badge.summary}</p>
      <p className={styles.question}>
        {start}
        <span className={styles.gap} role="img" aria-label="blank" />
        {end}
      </p>
      <p className={styles.choices}>
        {badge.choices.map((choice, index) => (
          <Fragment key={choice}>
            {index > 0 && (index === badge.choices.length - 1 ? " or " : ", ")}
            {crossedOut.includes(choice) ? (
              <s>{choice}</s>
            ) : (
              <button type="button" onClick={() => onAnswer(choice)}>
                {choice}
              </button>
            )}
          </Fragment>
        ))}
      </p>
      {hint && <p className={styles.hint}>{hint}</p>}
      <p className={styles.ways}>
        <button
          type="button"
          className={styles.skip}
          onClick={() => onAsk(isAgain ? undefined : { crossedOut, hint, isSkipped: true })}
        >
          Skip this one
        </button>
      </p>
    </>
  );
}
