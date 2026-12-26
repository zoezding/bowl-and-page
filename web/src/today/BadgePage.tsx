import { Fragment, useEffect, useRef, type Ref } from "react";
import type { FoundBadge } from "./api";
import { useDrawings } from "./drawings";
import { PencilBadge } from "./PencilBadge";
import type { Entry } from "./Today";
import styles from "./Today.module.css";

interface Props {
  entry?: Entry;
  emergency: string;
  /** The badge is still on its way here. */
  arriving: boolean;
  spot: Ref<HTMLDivElement>;
  onAnswer: (choice: string) => void;
  onColoured: () => void;
}

/** The right page: what the last entry brought. */
export function BadgePage({ entry, emergency, arriving, spot, onAnswer, onColoured }: Props) {
  const page = useRef<HTMLElement>(null);
  const badge = entry?.badge;

  // On a phone this page is below the sentence, so bring it into view.
  useEffect(() => {
    if (entry || emergency) page.current?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [entry?.id, entry?.hint, entry?.answer, arriving, emergency]);

  if (emergency) {
    return (
      <section ref={page} className={`${styles.right} ${styles.flat}`} aria-label="Emergency">
        <p className={styles.emergency} role="alert">
          {emergency.split("911").map((part, index) => (
            <Fragment key={index}>
              {index > 0 && <a href="tel:911">911</a>}
              {part}
            </Fragment>
          ))}
        </p>
      </section>
    );
  }

  return (
    <section ref={page} className={styles.right} aria-label="Badge">
      <div className={styles.wall}>
        <div ref={spot} className={styles.spot}>
          {entry && badge && !arriving ? (
            <Drawing key={entry.id} entry={entry} badge={badge} onColoured={onColoured} />
          ) : (
            !arriving && <div className={styles.ring} />
          )}
        </div>
      </div>
      <div
        className={styles.butter}
        data-on={entry?.answer !== undefined}
        data-slowly={entry?.coloured === "now"}
      />
      <div className={styles.words} aria-live="polite" data-arriving={arriving}>
        {!arriving && <Words key={entry?.id} entry={entry} onAnswer={onAnswer} />}
      </div>
    </section>
  );
}

function Drawing({ entry, badge, onColoured }: { entry: Entry; badge: FoundBadge; onColoured: () => void }) {
  const drawings = useDrawings(badge.id);
  const done = entry.coloured === "already";
  return (
    <>
      <div className={styles.shadow} />
      {done && <Rays />}
      {drawings && (
        <PencilBadge {...drawings} label={badge.name} coloured={entry.coloured} onColoured={onColoured} />
      )}
      {done && <DateStamp date={entry.writtenAt} />}
    </>
  );
}

function Words({ entry, onAnswer }: { entry?: Entry; onAnswer: (choice: string) => void }) {
  const name = useRef<HTMLHeadingElement>(null);
  const answered = entry?.answer !== undefined;
  const wasOpen = useRef(!answered);

  // The choices are gone after the right answer, so the keyboard needs a new place.
  useEffect(() => {
    if (answered && wasOpen.current) name.current?.focus({ preventScroll: true });
  }, [answered]);

  if (!entry) {
    return (
      <>
        <h2>Nothing here yet</h2>
        <p>Write a meal, and see what it touches.</p>
      </>
    );
  }
  if (!entry.badge) {
    return (
      <>
        <h2>Nothing new this time</h2>
        <p>You have found every badge this meal can bring for now.</p>
      </>
    );
  }

  const { badge, answer, crossedOut, hint, lesson, sources } = entry;
  if (answer !== undefined) {
    return (
      <>
        <h2 ref={name} tabIndex={-1}>
          {badge.name}
        </h2>
        <div className={entry.coloured === "now" ? styles.afterButter : undefined}>
          <p className={styles.lesson}>{lesson?.join(" ")}</p>
          <p className={styles.sources}>
            {sources?.length === 1 ? "Source: " : "Sources: "}
            {sources?.map((source, index) => (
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

  const [before, after] = badge.question.split("____");
  return (
    <>
      <h2>{badge.name}</h2>
      <p>{badge.summary}</p>
      <p className={styles.question}>
        {before}
        <span className={styles.gap} role="img" aria-label="blank" />
        {after}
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
    </>
  );
}

const Rays = () => (
  <svg className={styles.rays} viewBox="-100 -100 200 200" aria-hidden="true">
    {Array.from({ length: 12 }, (_, index) => (
      <line key={index} y1={-78} y2={index % 2 ? -88 : -95} transform={`rotate(${index * 30 + 8})`} />
    ))}
  </svg>
);

const month = new Intl.DateTimeFormat("en-US", { month: "short" });

const DateStamp = ({ date }: { date: Date }) => (
  <svg className={styles.stamp} viewBox="0 0 80 80" role="img" aria-label={`Coloured in on ${month.format(date)} ${date.getDate()}`}>
    <circle cx="40" cy="40" r="38" />
    <text x="40" y="30">
      {month.format(date).toUpperCase()}
    </text>
    <text x="40" y="58" className={styles.stampDay}>
      {date.getDate()}
    </text>
  </svg>
);
