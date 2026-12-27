import { type KeyboardEvent, useLayoutEffect, useRef, useState } from "react";
import type { Schemas } from "../api/server";
import styles from "./Today.module.css";

interface Props {
  entry: Schemas["Entry"];
  /** What went wrong. */
  note: string;
  busy: boolean;
  /** Only with what they changed, so it can be nothing. */
  onSave: (change: { words?: string; clock?: string }) => void;
  onDelete: () => void;
  onClose: () => void;
}

/** In the place of a sentence: when it was, what it says, and a way to delete it. */
export function EntryForm({ entry, note, busy, onSave, onDelete, onClose }: Props) {
  const [before] = useState({ words: entry.words, clock: entry.time.padStart(5, "0") });
  const [words, setWords] = useState(before.words);
  const [clock, setClock] = useState(before.clock);
  const box = useRef<HTMLTextAreaElement>(null);

  // They mostly want to add something.
  useLayoutEffect(() => {
    box.current!.focus();
    box.current!.setSelectionRange(before.words.length, before.words.length);
  }, []);

  function save() {
    const now = words.trim();
    if (!now) return box.current!.focus();
    onSave({
      words: now === before.words.trim() ? undefined : now,
      clock: clock === before.clock ? undefined : clock || undefined,
    });
  }

  function onKeyDown(event: KeyboardEvent) {
    if (event.key === "Escape") onClose();
    // While someone types Chinese or Japanese, Enter picks a word.
    if (event.target === box.current && event.key === "Enter" && !event.shiftKey && !event.nativeEvent.isComposing) {
      event.preventDefault();
      save();
    }
  }

  return (
    <form
      className={styles.edit}
      onKeyDown={onKeyDown}
      onSubmit={(event) => {
        event.preventDefault();
        save();
      }}
    >
      <input
        type="time"
        aria-label="Time"
        value={clock}
        readOnly={busy}
        onChange={(event) => setClock(event.target.value)}
      />
      <div className={styles.grows} data-words={words}>
        <textarea
          ref={box}
          className={styles.box}
          rows={1}
          maxLength={500}
          aria-label="What it says"
          value={words}
          readOnly={busy}
          onChange={(event) => setWords(event.target.value)}
        />
      </div>
      <button type="button" className={styles.delete} onClick={onDelete}>
        Delete
      </button>
      <div className={styles.save}>
        <button className={styles.write} type="submit">
          Save
        </button>
        <button type="button" onClick={onClose}>
          Never mind
        </button>
      </div>
      {note && (
        <p className={styles.note} role="alert">
          {note}
        </p>
      )}
    </form>
  );
}
