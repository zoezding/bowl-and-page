import { Fragment, useEffect, useRef } from "react";
import { Link } from "react-router";
import { glide } from "../stillness";
import { BackToToday } from "./DayBadges";
import { isEmergency, piecesOf } from "./safety";
import styles from "./Today.module.css";

interface Props {
  /** The fixed messages of today, from `content/`. */
  letters: string[];
  /** The one that stopped their badges, today or earlier. */
  stopped?: string;
  /** They are signed in, so they have Settings. */
  isMember: boolean;
  /** On a phone this page is below the sentence, so bring it into view when a message comes. */
  follows: boolean;
  /** Only when the book is open at an earlier day. */
  onBack?: () => void;
}

/** The right page when something sounds serious. The paper lies flat, and nothing stands on it. */
export function Letters({ letters, stopped, isMember, follows, onBack }: Props) {
  const page = useRef<HTMLElement>(null);
  const first = letters[0];
  useEffect(() => {
    if (follows && first) page.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [first, follows]);

  return (
    <section ref={page} className={`${styles.right} ${styles.flat}`} aria-label="Where to get help">
      {letters.map((words) => (
        <div key={words} className={styles.letter} role="alert">
          <Letter words={words} />
        </div>
      ))}
      {stopped && !letters.includes(stopped) && (
        <>
          {isMember && (
            <p className={styles.paused}>
              Badges, questions and reminders are paused. You can turn them back on in{" "}
              <Link to="/settings">Settings</Link>.
            </p>
          )}
          <details>
            <summary>See the phone numbers again</summary>
            <div className={styles.letter}>
              <Letter words={stopped} />
            </div>
          </details>
        </>
      )}
      {onBack && (
        <p className={styles.back}>
          <BackToToday onBack={onBack} />
        </p>
      )}
    </section>
  );
}

export function Letter({ words }: { words: string }) {
  const [first = "", ...rest] = words.split("\n\n");
  return (
    <>
      <h2 data-emergency={isEmergency(words)}>{withLinks(first)}</h2>
      {rest.map((paragraph) => (
        <p key={paragraph}>{withLinks(paragraph)}</p>
      ))}
    </>
  );
}

const withLinks = (paragraph: string) =>
  piecesOf(paragraph).map(({ words, isBold, to }, i) => {
    const piece = to ? <a href={to}>{words}</a> : words;
    return isBold ? <strong key={i}>{piece}</strong> : <Fragment key={i}>{piece}</Fragment>;
  });
