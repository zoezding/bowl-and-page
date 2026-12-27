import { type CSSProperties, type ReactNode, type Ref, useEffect, useRef } from "react";
import type { Schemas } from "../api/server";
import { markAt, WithMark } from "../frame/WithMark";
import { BadgePicture } from "./BadgePicture";
import { badgesOf, type Brought } from "./days";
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
  isArriving?: boolean;
  /** The badges that stand behind it, and not on the right page. */
  stickers?: Brought[];
  /** They just wrote it. */
  isNew?: boolean;
  /** Its form was here until now, so the keyboard goes on from here. */
  wasEdited?: boolean;
  onOpen?: () => void;
  onUndo?: () => void;
  onEdit?: () => void;
  onPoint?: () => void;
  /** They tapped its time. */
  onLight?: () => void;
  end?: Ref<HTMLSpanElement>;
}

/** The longer the day, the smaller its words. */
export const sizeFor = (entries: Schemas["Entry"][]) =>
  ({ "--letters": entries.reduce((sum, { words }) => sum + words.length, 0) }) as CSSProperties;

/** An entry as it was written, with what it brought behind it. The page for signing in only shows it. */
export function Sentence({
  entry, tapping, isArriving = false, stickers = badgesOf(entry), isNew = false, wasEdited = false, end, ...events
}: Props) {
  const { words, badge, time } = entry;
  const edit = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (wasEdited) edit.current?.focus({ preventScroll: true });
  }, []);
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

  const pieces = withMarks(words, marks, appearing);
  return (
    // A finger only passes by, and is gone again at once.
    <span className={styles.entry} onPointerEnter={({ pointerType }) => pointerType === "mouse" && events.onPoint?.()}>
      {events.onLight ? (
        <button type="button" className={styles.time} aria-label={`${time}, in its light`} onClick={events.onLight}>
          <time>{time}</time>
        </button>
      ) : (
        <time className={styles.time}>{time}</time>
      )}
      {pieces.slice(0, -1)}
      {/* What comes after the last word stays with it. */}
      <span className={styles.tail}>
        {pieces.at(-1)}
        <span ref={end} />
        {!isArriving && stickers.map((badge) => <Sticker key={badge.id} badge={badge} onOpen={events.onOpen} />)}{" "}
        {!isArriving && isNew && (
          <button type="button" className={styles.change} aria-label={`Undo “${words}”`} onClick={events.onUndo}>
            Undo
          </button>
        )}{" "}
        {!isArriving && events.onEdit && (
          <button
            ref={edit}
            type="button"
            className={styles.change}
            aria-label={`Edit “${words}”`}
            onClick={events.onEdit}
          >
            Edit
          </button>
        )}
      </span>{" "}
    </span>
  );
}

function Sticker({ badge, onOpen }: { badge: Brought } & Pick<Props, "onOpen">) {
  const picture = <BadgePicture {...badge} />;
  return onOpen ? (
    <button type="button" className={styles.sticker} onClick={onOpen}>
      {picture}
    </button>
  ) : (
    <span className={styles.sticker}>{picture}</span>
  );
}

/** Something else in the place of some words. */
type Mark = Schemas["Place"] & { piece: ReactNode };

const textAt = (words: string, { start, length }: Schemas["Place"]) => words.slice(start, start + length);

/** The last piece never has to break: the last word, a mark that ends the sentence, or nothing. */
function withMarks(words: string, marks: Mark[], plain: (text: string) => ReactNode) {
  const pieces: ReactNode[] = [];
  let next = 0;
  let length = 0;
  const add = (piece: ReactNode, end: number) => {
    if (end === next) return;
    pieces.push(<span key={next}>{piece}</span>);
    length = end - next;
    next = end;
  };
  marks.sort((one, other) => one.start - other.start);
  marks.forEach(({ start, length, piece }, index) => {
    const end = start + length;
    const comma = markAt(words.slice(end, marks[index + 1]?.start));
    add(plain(words.slice(next, start)), start);
    add(<WithMark mark={plain(comma)}>{piece}</WithMark>, end + comma.length);
  });
  const lastWord = /(?:^|\s)(\S{0,20})$/.exec(words.slice(next))?.[1] ?? "";
  const last = words.length - lastWord.length;
  add(plain(words.slice(next, last)), last);
  add(plain(lastWord), words.length);
  return length > 20 ? [...pieces, null] : pieces;
}
