import { useQuery, useQueryClient } from "@tanstack/react-query";
import { type FormEvent, type ReactNode, useRef, useState } from "react";
import { Link, Navigate } from "react-router";
import { get, post, Refused, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { useHeading } from "../frame/heading";
import { Top } from "../frame/Top";
import styles from "./Diary.module.css";
import { useDraft } from "./draft";
import { messageFor } from "./safety";

const LONGEST = 500;
/** From here on, the box says how many characters are left. */
const NEAR = 420;
/** How often the page asks whether Claude is done, and for how long. After that, they see it next time. */
const ASK_EVERY = 3_000;
const ASK_FOR = 60_000;

/** Today, as plain as it gets. The pages of the design replace it in 0.14a and 0.14b. */
export function Diary() {
  const { data: session, isPending } = useSession();
  if (isPending) return null;
  if (session?.who !== "guest" && session?.who !== "trial") return <Navigate to="/" replace />;
  return <Today isNew={session.who === "guest"} left={session.left ?? 0} keptUntil={session.keptUntil} />;
}

interface Props {
  /** They haven't written anything yet, so the two ticks come first. */
  isNew: boolean;
  left: number;
  keptUntil?: string;
}

function Today({ isNew, left, keptUntil }: Props) {
  const heading = useHeading("Today");
  const queries = useQueryClient();
  const box = useRef<HTMLTextAreaElement>(null);
  const [draft, setDraft] = useDraft();
  const [isAsking, setAsking] = useState(false);
  const [help, setHelp] = useState("");
  const [notSaved, setNotSaved] = useState<Schemas["NotSaved"]>();
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);

  const askUntil = useRef(Date.now() + ASK_FOR);
  const { data: days } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Schemas["Day"][]>("/api/days"),
    enabled: !isNew,
    refetchInterval: ({ state }) => isSorting(state.data) && Date.now() < askUntil.current && ASK_EVERY,
  });

  const over = draft.words.trim().length - LONGEST;

  async function write({ start, saveAs }: Pick<Schemas["NewEntry"], "start" | "saveAs"> = {}) {
    const words = draft.words.trim();
    if (busy) return;
    if (!words || over > 0) {
      box.current?.focus();
      return;
    }
    // Before anything else, and without waiting for the server.
    const message = messageFor(words);
    if (message) setHelp(message);
    if (isNew && !start) {
      if (!message) setAsking(true);
      return;
    }

    const id = draft.id ?? crypto.randomUUID();
    setDraft({ ...draft, id });
    setNote("");
    setBusy(true);
    try {
      const entry: Schemas["NewEntry"] = { id, words, start, saveAs };
      const written = await post<Schemas["WrittenEntry"]>("/api/entries", entry, AbortSignal.timeout(15_000));
      // Without an entry, their words stay in the box.
      setNotSaved(written.notSaved);
      if (!written.notSaved) setDraft({ words: "" });
      setAsking(false);
      askUntil.current = Date.now() + ASK_FOR;
      const session: Schemas["Session"] = { who: "trial", left: written.left, keptUntil: written.keptUntil };
      queries.setQueryData(["session"], session);
      await queries.invalidateQueries({ queryKey: ["days"] });
    } catch (error) {
      setNote(whatWentWrong(error));
      // The server knows more than this page, such as that another phone wrote the third entry.
      if (error instanceof Refused) await queries.invalidateQueries({ queryKey: ["session"] });
    } finally {
      setBusy(false);
    }
  }

  let page: ReactNode;
  if (help) {
    page = <Help message={help} onBack={() => setHelp("")} />;
  } else if (left === 0) {
    page = (
      <p className={styles.closed}>
        Sign-ups open later. {keptUntil && `What you wrote is kept until ${dayAndMonth(keptUntil)}.`}
      </p>
    );
  } else if (isAsking) {
    page = <TwoTicks busy={busy} onWrite={(start) => write({ start })} onBack={() => setAsking(false)} />;
  } else {
    page = (
      <form
        onSubmit={(event) => {
          event.preventDefault();
          write();
        }}
      >
        <textarea
          ref={box}
          className={styles.box}
          rows={3}
          value={draft.words}
          readOnly={busy}
          aria-label="What did you eat?"
          placeholder="What did you eat?"
          aria-describedby="left"
          onChange={(event) => {
            setDraft({ words: event.target.value });
            setNotSaved(undefined);
          }}
        />
        <div className={styles.row}>
          <button className={styles.write} type="submit" disabled={over > 0}>
            Write it down
          </button>
          <p id="left" className={styles.small} data-over={over > 0}>
            {howMuchIsLeft(over, isNew, left)}
          </p>
        </div>
        {notSaved && !busy && (
          <NotSaved
            {...notSaved}
            onSave={(saveAs) => write({ saveAs })}
            onNo={() => {
              setDraft({ words: "" });
              setNotSaved(undefined);
              box.current?.focus();
            }}
          />
        )}
      </form>
    );
  }

  return (
    <div className={styles.page}>
      <Top />
      <main>
        <h1 ref={heading} tabIndex={-1}>
          Today
        </h1>
        {page}
        <p className={styles.note} role="alert">
          {note}
        </p>
        <p className={styles.sorting} role="status">
          {!help && isSorting(days) && "Saved. Still sorting it out."}
        </p>
        {!help && days?.map((day, i) => <OneDay key={day.date} day={day} isToday={i === 0} />)}
        {left > 0 && keptUntil && days?.some((day) => day.entries.length > 0) && (
          <p className={styles.small}>What you wrote is kept until {dayAndMonth(keptUntil)}.</p>
        )}
        <p className={styles.small}>
          General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
        </p>
      </main>
    </div>
  );
}

/** The fixed reply to an entry that isn't for the diary, and what they can do then. */
function NotSaved({ reply, link, offer, onSave, onNo }: Schemas["NotSaved"] & {
  onSave: (saveAs: Schemas["SaveAs"]) => void;
  onNo: () => void;
}) {
  return (
    <>
      <p className={styles.notSaved} role="alert">
        {reply}
      </p>
      <div className={styles.row}>
        {link && <Link to={link.to}>{link.name}</Link>}
        {offer && (
          <button className={styles.back} type="button" onClick={() => onSave(offer)}>
            {offer === "meal" ? "Yes, save it" : "It is food. Save it anyway"}
          </button>
        )}
        {offer === "meal" && (
          <button className={styles.back} type="button" onClick={onNo}>
            No
          </button>
        )}
      </div>
    </>
  );
}

/** Claude is slow, or didn't answer. The server goes on asking by itself. */
const isSorting = (days?: Schemas["Day"][]) =>
  days?.some((day) => day.entries.some((entry) => entry.state === "waiting")) ?? false;

function howMuchIsLeft(over: number, isNew: boolean, left: number) {
  if (over > 0) return `That’s ${over} ${over === 1 ? "character" : "characters"} over. Try one meal at a time.`;
  if (LONGEST + over > NEAR) return `${-over} ${over === -1 ? "character" : "characters"} left`;
  if (isNew && left === 3) return "Three to try, no account needed.";
  return `${left} ${left === 1 ? "entry" : "entries"} left to try.`;
}

function whatWentWrong(error: unknown) {
  if (!(error instanceof Refused)) return "Not saved. Check your connection and try again.";
  // These two show what to do by themselves.
  if (error.why === "trial_full" || error.why === "ticks_missing") return "Not saved.";
  return "Not saved. Try again in a moment.";
}

function TwoTicks({ busy, onWrite, onBack }: {
  busy: boolean;
  onWrite: (start: Schemas["Start"]) => void;
  onBack: () => void;
}) {
  const [adult, setAdult] = useState(false);
  const [ai, setAI] = useState(false);

  function submit(event: FormEvent) {
    event.preventDefault();
    onWrite({ adult, ai, timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone ?? "" });
  }

  return (
    <form className={styles.slip} onSubmit={submit} aria-labelledby="ticks">
      <h2 id="ticks">Two ticks before your first entry</h2>
      <label>
        <input type="checkbox" checked={adult} onChange={(event) => setAdult(event.target.checked)} autoFocus />
        I’m 18 or older
      </label>
      <label>
        <input type="checkbox" checked={ai} onChange={(event) => setAI(event.target.checked)} />
        Send what I write to your AI provider, which sorts it into foods and feelings
      </label>
      <p className={styles.small}>
        You can write three without an account. Until you sign in, we keep them for seven days, and only
        this browser can open them.
      </p>
      <div className={styles.row}>
        <button className={styles.write} type="submit" disabled={!adult || !ai || busy}>
          Write it down
        </button>
        <button className={styles.back} type="button" onClick={onBack}>
          Go back
        </button>
      </div>
    </form>
  );
}

/** The message comes from `content/`. Its phone numbers can be tapped. */
function Help({ message, onBack }: { message: string; onBack: () => void }) {
  const [first = "", ...rest] = message.split("\n\n");
  return (
    <section className={styles.help} role="alert">
      <h2 data-short={rest.length === 0}>{withNumbers(first)}</h2>
      {rest.map((words) => (
        <p key={words}>{withNumbers(words)}</p>
      ))}
      <button className={styles.back} type="button" onClick={onBack}>
        Go back to what I wrote
      </button>
    </section>
  );
}

const withNumbers = (words: string) =>
  words.split(/\b(911|988)\b/).map((part, i) =>
    i % 2 ? (
      <a key={i} href={`tel:${part}`}>
        {part}
      </a>
    ) : (
      part
    ),
  );

function OneDay({ day, isToday }: { day: Schemas["Day"]; isToday: boolean }) {
  if (day.entries.length === 0) return null;
  return (
    <section className={styles.day} aria-label={isToday ? "Today" : dayAndMonth(day.date)}>
      {!isToday && <h2>{dayAndMonth(day.date)}</h2>}
      <ul>
        {day.entries.map(({ id, words, time }) => (
          <li key={id}>
            <span className={styles.time}>{time}</span> {words}
          </li>
        ))}
      </ul>
    </section>
  );
}

/** "January 3", for the "2027-01-03" of the server. */
const dayAndMonth = (date: string) =>
  new Date(date).toLocaleDateString("en-US", { month: "long", day: "numeric", timeZone: "UTC" });
