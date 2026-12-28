import { type FormEvent, useEffect, useRef } from "react";
import { Link } from "react-router";
import { Letter } from "../today/Letters";
import { SaveAnyway } from "../today/NotSaved";
import { tooLong, type useWriting } from "../today/writing";
import styles from "./Home.module.css";

interface Props {
  writing: ReturnType<typeof useWriting>;
  isWide: boolean;
  /** They came with an invite, and just sat down. For everyone else, the plate first says what this is. */
  isFriend: boolean;
}

/** What the plate asks. They answer right on it. */
export function Question({ writing, isWide, isFriend }: Props) {
  const { box, field, words, change, over, write, isAsking, help, setHelp, notSaved, note, busy } = writing;
  const heading = useRef<HTMLHeadingElement>(null);
  const placeholder = isWide ? "Type it, or drag it here" : isFriend ? "Type it, or tap a food" : "What did you eat?";

  // Some buttons are gone once they are pressed, such as “Sit down” and “No”. The keyboard goes on from here. Someone
  // who just opened the page hasn't pressed anything.
  const hasPressed = useRef(isFriend);
  useEffect(() => {
    if (isAsking || help || busy) hasPressed.current = true;
    if (!hasPressed.current || isAsking || help || document.activeElement !== document.body) return;
    // On a phone, the box would bring up a keyboard that covers half of the foods.
    const isTouch = matchMedia("(pointer: coarse)").matches;
    (isTouch ? heading : box).current?.focus({ preventScroll: true });
  }, [isAsking, help, busy, notSaved]);

  if (help) {
    return (
      <div className={styles.help}>
        <div role="alert">
          <Letter words={help} />
        </div>
        <button type="button" onClick={() => setHelp("")}>
          Go back to what I wrote
        </button>
      </div>
    );
  }

  // “Not saved.” in big words, and the reason below it.
  const end = notSaved ? notSaved.reply.indexOf(". ") + 1 : 0;
  const reply = over > 0 ? tooLong(over) : notSaved?.reply.slice(end + 1);
  return (
    <div className={styles.ask} data-more={reply !== undefined}>
      <h1 ref={heading} tabIndex={-1} className={styles.title}>
        {notSaved ? notSaved.reply.slice(0, end) : isFriend ? "What did you eat last?" : "Every bowl has a page"}
      </h1>
      {!isFriend && !reply && <p className={styles.about}>A food diary that explains what’s on your plate.</p>}
      {reply && (
        <p className={styles.reply} data-long={reply.length > 60} role="alert">
          {reply} {notSaved?.link && <Link to={notSaved.link.to}>{notSaved.link.name}</Link>}
        </p>
      )}
      <form
        onSubmit={(event: FormEvent) => {
          event.preventDefault();
          write();
        }}
      >
        <div className={styles.grows} data-words={words || placeholder}>
          <textarea
            {...field}
            className={styles.box}
            aria-label="What did you eat last?"
            aria-invalid={reply !== undefined}
            placeholder={placeholder}
          />
        </div>
        <button className={styles.button} type="submit" disabled={over > 0}>
          Write it down
        </button>
      </form>
      {note && !isAsking && (
        <p className={styles.problem} role="alert">
          {note}
        </p>
      )}
      {notSaved?.offer && !busy && (
        <p className={styles.anyway}>
          <SaveAnyway offer={notSaved.offer} onSave={(saveAs) => write({ saveAs })} onNo={() => change("")} />
        </p>
      )}
    </div>
  );
}
