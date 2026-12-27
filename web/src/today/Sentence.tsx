import type { Ref } from "react";
import type { Schemas } from "../api/server";
import { drawingOf } from "../badges/drawings";
import { timingOf } from "./motion";
import styles from "./Today.module.css";

interface Props {
  entry: Schemas["Entry"];
  /** Its words are appearing one by one. */
  isArriving: boolean;
  isColouring: boolean;
  /** Its badge is on the right page. */
  isOpen: boolean;
  onOpen: () => void;
  onUndo: () => void;
  end?: Ref<HTMLSpanElement>;
}

/** An entry as it was written, with its badge behind it. */
export function Sentence({ entry, isArriving, isColouring, isOpen, onOpen, onUndo, end }: Props) {
  const { words, badge, time } = entry;
  const { firstWord, step } = timingOf(words);

  // The food that brought the badge turns butter once its question is answered.
  const learned = badge?.coloured && badge.broughtBy;
  const from = learned?.start ?? words.length;
  const to = from + (learned?.length ?? 0);

  let count = 0;
  const appearing = (text: string) =>
    text.split(/(\s+)/).map((part, index) =>
      /\S/.test(part) ? (
        <span
          key={index}
          className={isArriving ? styles.appears : undefined}
          style={isArriving ? { animationDelay: `${firstWord + count++ * step}ms` } : undefined}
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
      {badge && !isArriving && (!isOpen || (badge.coloured && !isColouring)) && (
        <button
          type="button"
          className={styles.sticker}
          onClick={onOpen}
          aria-label={badge.coloured ? badge.name : `${badge.name}, not coloured in yet`}
        >
          <img src={drawingOf(badge.id, badge.coloured ? "colour" : "outline")} alt="" />
        </button>
      )}{" "}
      {!isArriving && (
        <button type="button" className={styles.undo} aria-label={`Undo “${words}”`} onClick={onUndo}>
          Undo
        </button>
      )}{" "}
    </span>
  );
}
