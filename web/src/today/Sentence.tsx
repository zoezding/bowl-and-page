import type { ReactNode, Ref } from "react";
import type { Schemas } from "../api/server";
import { drawingOf } from "../badges/drawings";
import { timingOf } from "./motion";
import styles from "./Today.module.css";

interface Props {
  entry: Schemas["Entry"];
  /** Their own words are the answers right now, so they can be tapped here. */
  tapping?: {
    choices: Schemas["EntryChoice"][];
    /** Wrong answers so far. */
    crossedOut: string[];
    onTap: (choice: string) => void;
  };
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
export function Sentence({ entry, tapping, isArriving, isColouring, isOpen, onOpen, onUndo, end }: Props) {
  const { words, badge, time } = entry;
  const { firstWord, step } = timingOf(words);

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

  // The food they tapped, or that brought the badge, turns butter once its question is answered.
  const learned = badge?.coloured && (badge.coloured.learned ?? badge.broughtBy);
  const marks: Mark[] = tapping
    ? tapping.choices.flatMap(({ word, place }) =>
        place
          ? {
              ...place,
              piece: tapping.crossedOut.includes(word) ? (
                <s className={styles.crossedOut}>{word}</s>
              ) : (
                <button type="button" className={styles.tappable} onClick={() => tapping.onTap(word)}>
                  {word}
                </button>
              ),
            }
          : [],
      )
    : learned
      ? [{ ...learned, piece: <mark className={styles.learned}>{appearing(textAt(words, learned))}</mark> }]
      : [];

  return (
    <span className={styles.entry}>
      <time className={styles.time}>{time}</time>
      {withMarks(words, marks, appearing)}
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

/** Something else in the place of some words. */
type Mark = Schemas["Place"] & { piece: ReactNode };

const textAt = (words: string, { start, length }: Schemas["Place"]) => words.slice(start, start + length);

function withMarks(words: string, marks: Mark[], plain: (text: string) => ReactNode) {
  const pieces: ReactNode[] = [];
  let next = 0;
  for (const { start, length, piece } of marks.sort((one, other) => one.start - other.start)) {
    pieces.push(
      <span key={next}>{plain(words.slice(next, start))}</span>,
      <span key={`at ${start}`}>{piece}</span>,
    );
    next = start + length;
  }
  return [...pieces, <span key={next}>{plain(words.slice(next))}</span>];
}
