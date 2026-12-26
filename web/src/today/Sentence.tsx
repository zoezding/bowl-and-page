import type { Ref } from "react";
import { drawingOf } from "../badges/drawings";
import { timingOf } from "./motion";
import type { Entry } from "./Today";
import styles from "./Today.module.css";

interface Props {
  entry: Entry;
  /** Its words are appearing one by one. */
  arriving: boolean;
  /** Its badge is on the right page. */
  open: boolean;
  onOpen: () => void;
  end?: Ref<HTMLSpanElement>;
}

/** An entry as it was written, with its badge behind it. */
export function Sentence({ entry, arriving, open, onOpen, end }: Props) {
  const { words, badge, answer, writtenAt } = entry;
  const time = `${writtenAt.getHours()}:${String(writtenAt.getMinutes()).padStart(2, "0")}`;
  const { firstWord, step } = timingOf(words);

  // The food that brought the badge turns butter once its question is answered.
  const learned = answer === undefined ? undefined : badge?.broughtBy;
  const from = learned?.start ?? words.length;
  const to = from + (learned?.length ?? 0);

  let count = 0;
  const appearing = (text: string) =>
    text.split(/(\s+)/).map((part, index) =>
      /\S/.test(part) ? (
        <span
          key={index}
          className={arriving ? styles.appears : undefined}
          style={arriving ? { animationDelay: `${firstWord + count++ * step}ms` } : undefined}
        >
          {part}
        </span>
      ) : (
        part
      ),
    );

  return (
    <span className={styles.entry}>
      <time className={styles.time}>{time}</time>
      {appearing(words.slice(0, from))}
      {learned && <mark className={styles.learned}>{appearing(words.slice(from, to))}</mark>}
      {appearing(words.slice(to))}
      <span ref={end} />
      {/* While its badge is on the right page, wait until the pencil is done. */}
      {badge && !arriving && (!open || entry.coloured === "already") && (
        <button
          type="button"
          className={styles.sticker}
          onClick={onOpen}
          aria-label={answer === undefined ? `${badge.name}, not coloured in yet` : badge.name}
        >
          <img src={drawingOf(badge.id, answer === undefined ? "outline" : "colour")} alt="" />
        </button>
      )}{" "}
    </span>
  );
}
