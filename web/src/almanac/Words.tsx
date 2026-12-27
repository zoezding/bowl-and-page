import { Fragment, useEffect, useRef, type ReactNode } from "react";
import { Link } from "react-router";
import type { Schemas } from "../api/server";
import { keepMarks } from "../frame/WithMark";
import styles from "./Almanac.module.css";
import { addressOfSection, type Section } from "./book";

export type Word = Schemas["Word"];
/** What a slip of paper over the page says. */
export type Slip = Word | Schemas["Card"];

interface Props {
  sentence: string;
  words: Word[];
  onOpen: (word: Word) => void;
}

/** A sentence in which some words can be tapped. */
export function Sentence({ sentence, words, onOpen }: Props) {
  const pieces: ReactNode[] = [];
  let rest = sentence;
  const inHere = words
    .filter(({ word }) => sentence.includes(word))
    .sort((a, b) => sentence.indexOf(a.word) - sentence.indexOf(b.word));
  for (const word of inHere) {
    const start = rest.indexOf(word.word);
    if (start < 0) continue;
    pieces.push(rest.slice(0, start), <Tappable key={word.word} word={word} onOpen={onOpen} />);
    rest = rest.slice(start + word.word.length);
  }
  return keepMarks([...pieces, rest]);
}

function Tappable({ word, onOpen }: { word: Word; onOpen: (word: Word) => void }) {
  if (word.leadsTo?.length === 1) {
    return (
      <Link className={styles.tappable} to={addressOfSection(word.leadsTo[0]!)}>
        {word.word}
      </Link>
    );
  }
  if (word.page) {
    return (
      <a className={styles.tappable} href={word.page} target="_blank" rel="noreferrer">
        {word.word}
      </a>
    );
  }
  return (
    <button type="button" className={styles.tappable} onClick={() => onOpen(word)}>
      {word.word}
    </button>
  );
}

interface SlipProps {
  slip: Slip;
  /** The name of every section, by its id. */
  names: Map<string, string>;
  /** The section it lies on. */
  open: string;
  onClose: () => void;
}

/** What a word opens: a slip of paper that lies over the page. */
export function PaperSlip({ slip, names, open, onClose }: SlipProps) {
  const paper = useRef<HTMLDivElement>(null);
  const close = useRef(onClose);
  useEffect(() => {
    close.current = onClose;
  });

  // The keyboard goes to the slip, and back to the word when it closes.
  useEffect(() => {
    const before = document.activeElement as HTMLElement | null;
    paper.current?.focus({ preventScroll: true });
    const onKey = (event: KeyboardEvent) => event.key === "Escape" && close.current();
    const onDown = (event: PointerEvent) =>
      paper.current?.contains(event.target as Node) || close.current();
    addEventListener("keydown", onKey);
    addEventListener("pointerdown", onDown);
    return () => {
      removeEventListener("keydown", onKey);
      removeEventListener("pointerdown", onDown);
      if (before?.isConnected) before.focus({ preventScroll: true });
    };
  }, [slip]);

  const title = "title" in slip ? slip.title : slip.word;
  return (
    <div ref={paper} className={styles.slip} role="dialog" aria-label={title} tabIndex={-1}>
      <button type="button" className={styles.close} aria-label="Close" onClick={onClose}>
        ×
      </button>
      <p className={styles.slipTitle}>{title}</p>
      {"title" in slip ? (
        <>
          <p>{slip.text.join(" ")}</p>
          <p className={styles.slipSources}>
            <Links sources={slip.sources} />
          </p>
        </>
      ) : (
        <>
          {slip.says && <p>{slip.says}</p>}
          {slip.leadsTo && (
            <ul>
              {slip.leadsTo.map((id) => (
                <li key={id}>
                  <Link to={addressOfSection(id)}>{names.get(id)}</Link>
                </li>
              ))}
            </ul>
          )}
          {slip.table && (
            <dl>
              {slip.table.map((row) => (
                <Fragment key={row.words}>
                  <dt>{row.words}</dt>
                  <dd>
                    {row.means}.{" "}
                    {row.section !== open && (
                      <Link to={addressOfSection(row.section)}>{names.get(row.section)}</Link>
                    )}
                  </dd>
                </Fragment>
              ))}
            </dl>
          )}
        </>
      )}
    </div>
  );
}

export const Links = ({ sources }: { sources: Section["sources"] }) =>
  sources.map((source, index) => (
    <Fragment key={source.url}>
      {index > 0 && " · "}
      <a href={source.url} target="_blank" rel="noreferrer">
        {source.name}
      </a>
    </Fragment>
  ));
