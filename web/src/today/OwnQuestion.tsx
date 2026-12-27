import type { Schemas } from "../api/server";
import type { Asked } from "./BadgePage";
import styles from "./Today.module.css";

/** Whether the answers are words of the sentence, and not buttons. */
export const isAboutTheirWords = (question: Schemas["EntryQuestion"]) =>
  question.choices.some(({ place }) => place);

interface Props {
  question: Schemas["EntryQuestion"];
  hint?: Asked["hint"];
  onSkip: () => void;
}

/**
 * A question whose answer they tap in their sentence. On a computer it is on the right page, and on a
 * phone right under the sentence. So it is there twice, and the style sheet shows one of them.
 */
export function OwnQuestion({ question, hint, onSkip }: Props) {
  return (
    <>
      <div className={styles.pointing}>
        <svg className={styles.arrow} viewBox="0 0 58 28" aria-hidden="true">
          <path d="M55 22C38 28 17 21 4 5M3 18 4 4l14 3" />
        </svg>
        <p className={styles.question}>
          <WithGap text={question.text} /> Tap it.
        </p>
      </div>
      {hint && <p className={styles.hint}>{hint}</p>}
      <p className={styles.ways}>
        <button type="button" className={styles.skip} onClick={onSkip}>
          Skip this one
        </button>
      </p>
    </>
  );
}

/** With a line where the answer goes. Some only ask, and have none. */
export function WithGap({ text }: { text: string }) {
  const [start, end] = text.split("____");
  return (
    <>
      {start}
      {end !== undefined && <span className={styles.gap} role="img" aria-label="blank" />}
      {end}
    </>
  );
}
