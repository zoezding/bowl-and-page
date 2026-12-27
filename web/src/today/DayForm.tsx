import { type FormEvent, type KeyboardEvent, useEffect, useRef, useState } from "react";
import type { Schemas } from "../api/server";
import styles from "./Today.module.css";

type Entry = Schemas["Entry"];

/** What they changed about one entry. */
export interface Change {
  entry: Entry;
  words?: string;
  clock?: string;
  isGone?: boolean;
}

interface Props {
  entries: Entry[];
  /** What went wrong. */
  note: string;
  busy: boolean;
  /** Only with what they changed, so it can be nothing. */
  onSave: (changes: Change[]) => void;
  onClose: () => void;
}

/** A whole day at once, in the place of its sentences. Nothing is saved or deleted before they press Save. */
export function DayForm({ entries, note, busy, onSave, onClose }: Props) {
  const [typed, setTyped] = useState<Record<string, Omit<Change, "entry">>>({});
  const form = useRef<HTMLFormElement>(null);
  const rows = entries.map((entry) => ({
    entry, words: entry.words, clock: entry.time.padStart(5, "0"), isGone: false, ...typed[entry.id],
  }));
  const left = rows.filter(({ isGone }) => !isGone);

  // The button they pressed is gone.
  const boxes = () => [...form.current!.querySelectorAll<HTMLElement>("textarea")];
  useEffect(() => boxes()[0]?.focus({ preventScroll: true }), []);

  const type = ({ id }: Entry, change: Omit<Change, "entry">) =>
    setTyped({ ...typed, [id]: { ...typed[id], ...change } });

  function save(event?: FormEvent) {
    event?.preventDefault();
    const empty = left.findIndex(({ words }) => !words.trim());
    if (empty >= 0) return boxes()[empty]!.focus();
    onSave(
      rows.flatMap(({ entry, words, clock, isGone }) => {
        if (isGone) return { entry, isGone };
        const change = {
          words: words.trim() === entry.words.trim() ? undefined : words.trim(),
          clock: clock === entry.time.padStart(5, "0") ? undefined : clock || undefined,
        };
        return change.words || change.clock ? { entry, ...change } : [];
      }),
    );
  }

  function onKeyDown(event: KeyboardEvent) {
    if (event.key === "Escape") onClose();
    // While someone types Chinese or Japanese, Enter picks a word.
    const isInABox = event.target instanceof HTMLTextAreaElement;
    if (isInABox && event.key === "Enter" && !event.shiftKey && !event.nativeEvent.isComposing) {
      event.preventDefault();
      save();
    }
  }

  return (
    <form ref={form} className={styles.wholeDay} aria-label="Edit this day" onKeyDown={onKeyDown} onSubmit={save}>
      {left.map(({ entry, words, clock }) => (
        <div key={entry.id} className={styles.edit}>
          <input
            type="time"
            aria-label={`Time of “${entry.words}”`}
            value={clock}
            readOnly={busy}
            onChange={(event) => type(entry, { clock: event.target.value })}
          />
          <div className={styles.grows} data-words={words}>
            <textarea
              className={styles.box}
              rows={1}
              maxLength={500}
              aria-label={`What it says, at ${entry.time}`}
              value={words}
              readOnly={busy}
              onChange={(event) => type(entry, { words: event.target.value })}
            />
          </div>
          <button
            type="button"
            className={styles.delete}
            aria-label={`Delete “${entry.words}”`}
            onClick={() => {
              type(entry, { isGone: true });
              form.current!.querySelector<HTMLElement>("[type=submit]")!.focus({ preventScroll: true });
            }}
          >
            Delete
          </button>
        </div>
      ))}
      <p role="status">{left.length === 0 && "Everything on this day will be deleted when you save."}</p>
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
