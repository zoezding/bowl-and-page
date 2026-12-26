import { useLayoutEffect, useRef, useState, type FormEvent, type KeyboardEvent } from "react";
import { answerQuestion, type AnswerReply } from "../api/server";
import { drawingOf } from "../badges/drawings";
import { prefersStillness } from "../stillness";
import { writeEntry, type EntryReply, type FoundBadge } from "./api";
import { BadgePage } from "./BadgePage";
import { flyBird, timingOf } from "./motion";
import { Sentence } from "./Sentence";
import styles from "./Today.module.css";

/** One thing someone wrote, and how far its badge has come. */
export interface Entry {
  id: number;
  words: string;
  writtenAt: Date;
  badge?: FoundBadge;
  /** Wrong answers so far. */
  crossedOut: string[];
  hint?: string;
  /** The right answer, once it is given. */
  answer?: string;
  lesson?: string[];
  sources?: AnswerReply["sources"];
  coloured: "no" | "now" | "already";
}

const LONGEST = 500;
/** From this many letters on, a day is written smaller. */
const LONG_DAY = 160;
const weekday = new Intl.DateTimeFormat("en-US", { weekday: "long" });
const fullDate = new Intl.DateTimeFormat("en-US", { dateStyle: "long" });

export function Today() {
  const [entries, setEntries] = useState<Entry[]>([]);
  /** The entry on the right page. */
  const [openId, setOpenId] = useState<number | null>(null);
  /** The entry that is being written on the page right now, word by word. */
  const [arrivingId, setArrivingId] = useState<number | null>(null);
  const [draft, setDraft] = useState("");
  const [note, setNote] = useState("");
  const [emergency, setEmergency] = useState("");
  const [busy, setBusy] = useState(false);

  const desk = useRef<HTMLDivElement>(null);
  const bird = useRef<HTMLImageElement>(null);
  const day = useRef<HTMLParagraphElement>(null);
  const sentenceEnd = useRef<HTMLSpanElement>(null);
  const badgeSpot = useRef<HTMLDivElement>(null);
  const box = useRef<HTMLTextAreaElement>(null);

  const open = entries.find((entry) => entry.id === openId);
  const arriving = entries.find((entry) => entry.id === arrivingId);

  /** Turns to an entry. If a pencil was still at work on another one, that one is done. */
  const turnTo = (id: number, all: Entry[]) => {
    setEntries(all.map((entry) => (entry.coloured === "now" ? { ...entry, coloured: "already" } : entry)));
    setOpenId(id);
  };

  const change = (id: number, changes: Partial<Entry>) =>
    setEntries((all) => all.map((entry) => (entry.id === id ? { ...entry, ...changes } : entry)));

  // The badge pops out of the sentence and flies to its page.
  useLayoutEffect(() => {
    if (!arriving) return;
    // On a long day the newest words are at the bottom.
    day.current?.scrollTo({ top: day.current.scrollHeight });
    const arrived = () => setArrivingId(null);
    if (prefersStillness()) {
      arrived();
      return;
    }

    const timing = timingOf(arriving.words);
    if (!arriving.badge) {
      const timer = setTimeout(arrived, timing.fly);
      return () => clearTimeout(timer);
    }

    const origin = desk.current!.getBoundingClientRect();
    const end = sentenceEnd.current!.getBoundingClientRect();
    const spot = badgeSpot.current!.getBoundingClientRect();
    const small = Math.min(end.height * 1.1, 52);
    const flight = flyBird(
      bird.current!,
      {
        x: Math.min(end.right - origin.left + 6, origin.width - small),
        y: end.top - origin.top + (end.height - small) / 2,
        width: small,
      },
      { x: spot.left - origin.left, y: spot.top - origin.top, width: spot.width },
      timing,
    );
    flight.onfinish = arrived;
    return () => flight.cancel();
  }, [arriving?.id]);

  async function write(event?: FormEvent) {
    event?.preventDefault();
    const words = draft.trim();
    if (!words || busy) {
      box.current?.focus();
      return;
    }
    setBusy(true);
    setNote("");
    setEmergency("");
    try {
      const found = entries.flatMap((entry) => (entry.badge ? [entry.badge.id] : []));
      take(words, await writeEntry({ words, found }));
    } catch {
      setNote("The server isn’t answering. Your words are still here.");
    } finally {
      setBusy(false);
    }
  }

  function take(words: string, reply: EntryReply) {
    if (reply.emergency) {
      setEmergency(reply.emergency);
      return;
    }
    if (reply.foods.length === 0) {
      setNote("No food I know in there yet. Try “beef noodle soup”.");
      return;
    }
    const id = entries.length + 1;
    const entry: Entry = {
      id,
      words,
      writtenAt: new Date(),
      badge: reply.badge,
      crossedOut: [],
      coloured: "no",
    };
    turnTo(id, [...entries, entry]);
    setArrivingId(id);
    setDraft("");
    // Put a phone's keyboard away, because it covers the question.
    if (matchMedia("(pointer: coarse)").matches) box.current?.blur();
  }

  async function answer(entry: Entry, choice: string) {
    if (!entry.badge || busy) return;
    setBusy(true);
    setNote("");
    try {
      const reply = await answerQuestion({ badge: entry.badge.id, choice });
      if (reply.right) {
        const { lesson, sources } = reply;
        change(entry.id, { answer: choice, hint: undefined, lesson, sources, coloured: "now" });
      } else {
        change(entry.id, { crossedOut: [...entry.crossedOut, choice], hint: reply.hint });
      }
    } catch {
      setNote("The server isn’t answering. Try that answer again in a moment.");
    } finally {
      setBusy(false);
    }
  }

  function onKeyDown(event: KeyboardEvent) {
    // While someone types Chinese or Japanese, Enter picks a word.
    if (event.key === "Enter" && !event.shiftKey && !event.nativeEvent.isComposing) {
      event.preventDefault();
      write();
    }
  }

  const letters = entries.reduce((sum, entry) => sum + entry.words.length, 0);
  const placeholder = entries.length ? "What else?" : "Beef noodle soup with an egg and bok choy";
  const now = entries[0]?.writtenAt ?? new Date();

  return (
    <div className={styles.desk} ref={desk}>
      <header className={styles.site}>Bowl &amp; Page</header>

      <main className={styles.book}>
        <section className={styles.left} aria-label="Today">
          <h1 className={styles.day}>{weekday.format(now)}</h1>
          <p className={styles.date}>{fullDate.format(now)}</p>

          {entries.length > 0 && (
            <p ref={day} className={styles.entries} data-long={letters > LONG_DAY}>
              {entries.map((entry) => (
                <Sentence
                  key={entry.id}
                  entry={entry}
                  arriving={entry.id === arrivingId}
                  open={entry.id === openId && !emergency}
                  onOpen={() => {
                    setEmergency("");
                    setArrivingId(null);
                    turnTo(entry.id, entries);
                  }}
                  end={entry.id === arrivingId ? sentenceEnd : undefined}
                />
              ))}
            </p>
          )}

          <form className={styles.form} onSubmit={write}>
            <div className={styles.grows} data-words={draft || placeholder}>
              <textarea
                ref={box}
                className={styles.box}
                rows={1}
                maxLength={LONGEST}
                value={draft}
                aria-label="What did you eat?"
                placeholder={placeholder}
                onChange={(event) => setDraft(event.target.value)}
                onKeyDown={onKeyDown}
              />
            </div>
            <button className={styles.write} type="submit">
              Write<span className={styles.wide}> it down</span>
            </button>
          </form>
          <p className={styles.note} role="alert">
            {note}
          </p>
        </section>

        <BadgePage
          entry={open}
          emergency={emergency}
          arriving={open !== undefined && open.id === arrivingId}
          spot={badgeSpot}
          onAnswer={(choice) => open && answer(open, choice)}
          onColoured={() => open && change(open.id, { coloured: "already" })}
        />

        <p className={styles.small}>
          General knowledge, not medical advice. A dietitian hasn’t reviewed it yet. Nothing here is
          saved: reloading the page starts over.
        </p>
      </main>

      {arriving?.badge && (
        <img
          ref={bird}
          className={styles.bird}
          src={drawingOf(arriving.badge.id, "outline")}
          style={{ width: badgeSpot.current?.offsetWidth }}
          alt=""
        />
      )}
      <div className={styles.light} aria-hidden="true" />
    </div>
  );
}
