import { useQuery, useQueryClient } from "@tanstack/react-query";
import { type FormEvent, type KeyboardEvent, useEffect, useLayoutEffect, useRef, useState } from "react";
import { Link, Navigate } from "react-router";
import { keep, today as dayHere } from "../almanac/stickers";
import { answerQuestion, get, patch, post, Refused, remove, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { Top } from "../frame/Top";
import { useFromGoogle } from "../signIn/fromGoogle";
import { glide, prefersStillness } from "../stillness";
import { type Asked, BadgePage } from "./BadgePage";
import { type Day, dayAndMonth, inNumbers, inWords, weekdayAndDate } from "./days";
import { useDraft } from "./draft";
import { EntryForm } from "./EntryForm";
import { Letters } from "./Letters";
import { flyBird, timingOf } from "./motion";
import { NotSaved } from "./NotSaved";
import { isAboutTheirWords, OwnQuestion } from "./OwnQuestion";
import { messageFor } from "./safety";
import { Sentence } from "./Sentence";
import styles from "./Today.module.css";
import { TwoTicks } from "./TwoTicks";

type Entry = Schemas["Entry"];

const LONGEST = 500;
/** From here on, the page says how many characters are left. */
const NEAR = 420;
/** From this many letters on, a day is written smaller. */
const LONG_DAY = 160;
/** How often the page asks whether Claude is done, and for how long. After that, they see it next time. */
const ASK_EVERY = 3_000;
const ASK_FOR = 60_000;

/** The diary of whoever has an invite or an account. Everyone else goes home. */
export function Today() {
  const { data: session, isPending } = useSession();
  if (isPending) return null;
  switch (session?.who) {
    case "guest":
    case "trial":
      return <Book {...session} isNew={session.who === "guest"} left={session.left ?? 0} />;
    case "member":
      return <Book isNew={session.needsTicks ?? false} />;
    default:
      return <Navigate to="/" replace />;
  }
}

interface Props {
  /** They haven't written anything yet, so the two ticks come first. */
  isNew: boolean;
  /** Without a number, they are signed in and write as much as they like. */
  left?: number;
  keptUntil?: string;
  canSignIn?: boolean;
}

/** On the left what they wrote today, on the right the badge it brought. Earlier days are below. */
function Book({ isNew, left, keptUntil, canSignIn }: Props) {
  const heading = useHeading("Today");
  const queries = useQueryClient();
  const desk = useRef<HTMLDivElement>(null);
  const bird = useRef<HTMLImageElement>(null);
  const text = useRef<HTMLDivElement>(null);
  const sentenceEnd = useRef<HTMLSpanElement>(null);
  const badgeSpot = useRef<HTMLDivElement>(null);
  const under = useRef<HTMLDivElement>(null);
  const box = useRef<HTMLTextAreaElement>(null);
  const fromGoogle = useFromGoogle();

  const [draft, setDraft] = useDraft();
  const [isAsking, setAsking] = useState(false);
  const [help, setHelp] = useState("");
  const [notSaved, setNotSaved] = useState<Schemas["NotSaved"]>();
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  /** The entry they wrote or edited last, since they came. */
  const [last, setLast] = useState<{ id: string; isNew: boolean }>();
  /** The sentence that is a form right now. An entry can stand on two pages. */
  const [editing, setEditing] = useState<{ id: string; page: string }>();
  const [editedId, setEditedId] = useState<string>();
  /** The entry they just wrote, or whose badge they tapped. */
  const [openId, setOpenId] = useState<string>();
  /** The entry that is being written on the page right now, word by word. */
  const [arrivingId, setArrivingId] = useState<string>();
  /** The entry whose badge the pencil is colouring in right now. */
  const [colouringId, setColouringId] = useState<string>();
  /** How far the question of each entry has come. A reload starts it again. */
  const [asked, setAsked] = useState<Record<string, Asked | undefined>>({});

  const askUntil = useRef(Date.now() + ASK_FOR);
  const { data, isLoading, isError } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Day[]>("/api/days"),
    enabled: !isNew,
    refetchInterval: ({ state }) => isSorting(state.data) && Date.now() < askUntil.current && ASK_EVERY,
  });

  // Whatever sounded serious today, the latest first. Two entries can have the same message.
  const messages = data?.flatMap((day) => day.entries.flatMap(({ help }) => help ?? []).reverse());
  const letters = [...new Set([help, ...(messages ?? [])])].filter(Boolean);
  const stopped = data?.[0]?.stopped;
  const isHard = letters.length > 0 || stopped !== undefined;
  // After a wrong answer the server has another question, but it only comes the next time.
  const questions = useRef(new Map<string, Schemas["EntryQuestion"]>()).current;
  const withBadge = (entry: Entry): Entry => {
    // When something is hard, nothing stands on the paper, and nobody asks a question.
    if (!entry.badge || isHard) return { ...entry, badge: undefined };
    if (!questions.has(entry.id)) questions.set(entry.id, entry.badge.question);
    return { ...entry, badge: { ...entry.badge, question: questions.get(entry.id)! } };
  };
  const [onToday, ...past] = data?.map((day) => ({ ...day, entries: day.entries.map(withBadge) })) ?? [];
  const written = (day?: Day) => day?.entries.find(({ id }) => id === last?.id);
  // Last night's dinner is on yesterday. Today shows it this once, because its question comes up here.
  const savedTo = written(onToday) ? undefined : past.find(written);
  const visitor = savedTo && { ...written(savedTo)! };
  const today = onToday && visitor ? { ...onToday, entries: [...onToday.entries, visitor] } : onToday;
  const date = today?.date ?? dayHere();
  // The same entry can be in here twice. The first one is the one they look at.
  const newest = (today ? [today, ...past] : []).flatMap((day) => [...day.entries].reverse());
  // Once all three are written, an earlier day can be the latest one.
  const latest = left === 0 ? newest : newest.slice(0, today?.entries.length ?? 0);
  const open =
    newest.find(({ id }) => id === openId) ??
    latest.find(({ badge, state }) => badge || state === "waiting") ??
    latest[0];
  const arriving = newest.find(({ id }) => id === arrivingId);
  const edited = newest.find(({ id }) => id === editedId);
  const askedOpen = open && asked[open.id];
  /** The question that is open, when its answer is one of their words. */
  const ownQuestion =
    open?.badge &&
    isAboutTheirWords(open.badge.question) &&
    (!open.badge.coloured || askedOpen?.isAgain) &&
    !askedOpen?.isSkipped
      ? open.badge.question
      : undefined;
  const isTapping = ownQuestion !== undefined && !arriving;

  // On a phone, their sentence and the question under it come into view.
  useEffect(() => {
    if (isTapping && openId) under.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [isTapping, openId, askedOpen?.hint]);

  const over = draft.words.trim().length - LONGEST;

  // The badge pops out of the sentence and flies to its page.
  useLayoutEffect(() => {
    if (!arriving) return;
    // On a long day the newest words are at the bottom.
    text.current?.scrollTo({ top: text.current.scrollHeight });
    const arrived = () => setArrivingId(undefined);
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

  async function write({ start, saveAs }: Pick<Schemas["NewEntry"], "start" | "saveAs"> = {}) {
    const words = draft.words.trim();
    if (busy) return;
    if (!words || over > 0) {
      box.current?.focus();
      return;
    }
    // Before anything else, and without waiting for the server.
    const message = messageFor(words);
    setHelp(message ?? "");
    if (message) putKeyboardAway();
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
      setNotSaved(written.notSaved);
      // Without an entry, their words stay in the box.
      if (!written.notSaved) {
        setDraft({ words: "" });
        setLast({ id, isNew: true });
        turnTo(id);
        setArrivingId(id);
        putKeyboardAway();
      }
      setAsking(false);
      askUntil.current = Date.now() + ASK_FOR;
      const { left, keptUntil } = written;
      queries.setQueryData<Schemas["Session"]>(["session"], (before) => ({
        who: keptUntil ? "trial" : "member",
        left,
        keptUntil,
        canSignIn: before?.canSignIn,
      }));
      await queries.invalidateQueries({ queryKey: ["days"] });
    } catch (error) {
      setNote(whatWentWrong(error));
      // The server knows more than this page, such as that another phone wrote the third entry.
      if (error instanceof Refused) await queries.invalidateQueries({ queryKey: ["session"] });
    } finally {
      setBusy(false);
    }
  }

  /** It covers the question on a phone. */
  function putKeyboardAway() {
    if (matchMedia("(pointer: coarse)").matches) box.current?.blur();
  }

  /** If a pencil was still at work on another badge, that one is done. */
  function turnTo(id: string) {
    setOpenId(id);
    setArrivingId(undefined);
    setColouringId(undefined);
  }

  async function answer({ id, badge }: Entry, choice: string) {
    if (!badge || busy) return;
    const before = asked[id];
    const ask = (now?: Asked) => setAsked((all) => ({ ...all, [id]: now }));
    setOpenId(id);
    setBusy(true);
    try {
      const { right, hint, lesson = [], sources = [] } = await answerQuestion({
        badge: badge.id, question: badge.question.id, choice, entry: id,
      });
      if (!right) {
        ask({ ...before, crossedOut: [...(before?.crossedOut ?? []), choice], hint });
        return;
      }
      ask();
      if (badge.coloured) return;
      const learned = badge.question.choices.find(({ word }) => word === choice)?.place;
      const coloured = { ...badge, coloured: { date, lesson, sources, learned } };
      queries.setQueryData<Day[]>(["days"], (days) =>
        days?.map((day) => ({
          ...day,
          entries: day.entries.map((entry) => (entry.id === id ? { ...entry, badge: coloured } : entry)),
        })),
      );
      setColouringId(id);
      // So the book in this browser has it in colour too.
      keep(badge.id);
    } catch {
      ask({ crossedOut: [], ...before, hint: "The server isn’t answering. Try that answer again in a moment." });
    } finally {
      setBusy(false);
    }
  }

  function skip({ id, badge }: Entry) {
    const before = asked[id];
    setOpenId(id);
    setAsked({ ...asked, [id]: before?.isAgain ? undefined : { crossedOut: [], ...before, isSkipped: true } });
    if (!badge || badge.coloured) return;
    // So another question comes the next time. If this doesn't arrive, it's the same one, and that's fine.
    answerQuestion({ badge: badge.id, question: badge.question.id, entry: id }).catch(() => {});
  }

  async function edit(entry: Entry, day: string, { words, clock }: { words?: string; clock?: string }) {
    if (busy) return;
    if (!words && !clock) return closeForm();
    // As when they write: before anything else, and without waiting for the server.
    if (words) setHelp(messageFor(words) ?? "");
    setNote("");
    setBusy(true);
    try {
      const change: Schemas["EntryChange"] = { words, time: clock ? { day, clock } : undefined };
      await patch(`/api/entries/${entry.id}`, change, AbortSignal.timeout(15_000));
    } catch (error) {
      // Another tab may have deleted it. Then there is nothing left to change.
      if (!(error instanceof Refused && error.status === 404)) return setNote(whatWentWrong(error));
    } finally {
      setBusy(false);
    }
    askUntil.current = Date.now() + ASK_FOR;
    turnTo(entry.id);
    // A new time can take it to yesterday, and then Today says so.
    if (today?.entries.includes(entry)) setLast({ id: entry.id, isNew: false });
    await queries.invalidateQueries({ queryKey: ["days"] });
    closeForm();
  }

  function closeForm() {
    setNote("");
    setEditedId(editing?.id);
    setEditing(undefined);
  }

  async function undo(id: string) {
    setNote("");
    try {
      await remove(`/api/entries/${id}`, AbortSignal.timeout(15_000));
    } catch (error) {
      // Another tab may have been faster. Then it's gone, as they wanted.
      if (!(error instanceof Refused && error.status === 404)) {
        setNote(`Not ${editing ? "deleted" : "undone"}. ${error instanceof Refused ? "Try again in a moment." : "Check your connection and try again."}`);
        return;
      }
    }
    setHelp("");
    setEditing(undefined);
    setOpenId(undefined);
    // The button they pressed goes away, and the keyboard needs a place to go on from.
    heading.current?.focus({ preventScroll: true });
    await Promise.all(["session", "days"].map((key) => queries.invalidateQueries({ queryKey: [key] })));
  }

  function onKeyDown(event: KeyboardEvent) {
    // While someone types Chinese or Japanese, Enter picks a word.
    if (event.key === "Enter" && !event.shiftKey && !event.nativeEvent.isComposing) {
      event.preventDefault();
      write();
    }
  }

  const sentencesOf = (day: Day) =>
    day.entries.map((entry) => editing?.id === entry.id && editing.page === day.date ? (
      <EntryForm
        key={entry.id}
        entry={entry}
        note={note}
        busy={busy}
        onSave={(change) => edit(entry, entry === visitor ? savedTo!.date : day.date, change)}
        onDelete={() => undo(entry.id)}
        onClose={closeForm}
      />
    ) : (
      <Sentence
        key={entry.id}
        entry={entry}
        tapping={
          isTapping && entry === open
            ? {
                choices: ownQuestion.choices,
                crossedOut: askedOpen?.crossedOut ?? [],
                onTap: (choice) => answer(entry, choice),
              }
            : undefined
        }
        isArriving={entry.id === arriving?.id}
        isColouring={entry.id === colouringId}
        isOpen={entry.id === open?.id}
        isNew={last?.isNew === true && entry.id === last.id}
        wasEdited={entry === edited}
        onOpen={() => turnTo(entry.id)}
        onUndo={() => undo(entry.id)}
        onEdit={() => startEditing(entry, day)}
        end={entry === arriving ? sentenceEnd : undefined}
      />
    ));
  function startEditing(entry: Entry, day: Day) {
    setNote("");
    setEditedId(undefined);
    setEditing({ id: entry.id, page: day.date });
  }
  const isAskedAbout = (day: Day) => isTapping && day.entries.includes(open!);
  /** Only on a phone. It keeps its place while the badge is still flying. */
  const questionUnder = (day: Day) =>
    open &&
    ownQuestion &&
    day.entries.includes(open) && (
      <div ref={under} className={styles.under} data-waiting={!isTapping} aria-live="polite">
        <OwnQuestion question={ownQuestion} hint={askedOpen?.hint} onSkip={() => skip(open)} />
      </div>
    );
  const earlier = past.map((day) => (
    <section key={day.date}>
      <h2>{weekdayAndDate(day.date)}</h2>
      <div className={styles.sentences} data-asking={isAskedAbout(day)}>
        {sentencesOf(day)}
      </div>
      {questionUnder(day)}
    </section>
  ));

  const theirs = inNumbers(data ?? []);
  const news = last ? undefined : newsFrom(fromGoogle);
  const letterCount = today?.entries.reduce((sum, { words }) => sum + words.length, 0) ?? 0;
  const placeholder = today?.entries.length ? "What else?" : "Beef noodle soup with an egg and bok choy";
  /** They did something, so on a phone the right page comes into view. */
  const follows = openId !== undefined || help !== "";

  return (
    <div className={styles.desk} ref={desk} data-more={past.length > 0} data-flat={isHard}>
      <Top />
      <main>
        <div className={styles.book}>
          <section className={styles.left} aria-label="Today">
            <h1 ref={heading} tabIndex={-1} className={styles.day}>
              {inWords(date, { weekday: "long" })}
            </h1>
            <p className={styles.date}>{inWords(date, { dateStyle: "long" })}</p>
            {news && !isLoading && (
              <p className={styles.news} data-good={fromGoogle.ending === "welcome"} role="status">
                {news}
              </p>
            )}

            {today && today.entries.length > 0 && (
              <div
                ref={text}
                className={styles.entries}
                data-long={letterCount > LONG_DAY}
                data-asking={isAskedAbout(today)}
              >
                {sentencesOf(today)}
              </div>
            )}
            {today && questionUnder(today)}
            {savedTo && !arriving && (
              <p className={styles.savedTo} role="status">
                Saved to {weekdayAndDate(savedTo.date)}.
              </p>
            )}

            {left === 0 ? (
              // In a hard time nobody is asked to come back and sign in.
              !isLoading &&
              !isHard && (
                <div className={styles.closed}>
                  <h2>{canSignIn && theirs ? `Keep your ${theirs}` : "Sign-ups open later."}</h2>
                  {canSignIn && theirs ? (
                    <>
                      <p>
                        Sign in to keep writing.{" "}
                        {keptUntil && `Without an account, this page is deleted on ${dayAndMonth(keptUntil)}.`}
                      </p>
                      <Link className={styles.write} to="/sign-in">
                        Sign in
                      </Link>
                    </>
                  ) : (
                    keptUntil && <p>What you wrote is kept until {dayAndMonth(keptUntil)}.</p>
                  )}
                </div>
              )
            ) : isAsking ? (
              <TwoTicks
                isMember={left === undefined}
                busy={busy}
                onWrite={(start) => write({ start })}
                onBack={() => setAsking(false)}
              />
            ) : (
              <>
                <form
                  className={styles.form}
                  onSubmit={(event: FormEvent) => {
                    event.preventDefault();
                    write();
                  }}
                >
                  <div className={styles.grows} data-words={draft.words || placeholder}>
                    <textarea
                      ref={box}
                      className={styles.box}
                      rows={1}
                      value={draft.words}
                      readOnly={busy}
                      aria-label="What did you eat?"
                      aria-describedby="left"
                      placeholder={placeholder}
                      onChange={(event) => {
                        setDraft({ words: event.target.value });
                        setNotSaved(undefined);
                      }}
                      onKeyDown={onKeyDown}
                    />
                  </div>
                  <button className={styles.write} type="submit" disabled={over > 0}>
                    Write<span className={styles.wide}> it down</span>
                  </button>
                </form>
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
                <p id="left" className={styles.count} data-over={over > 0}>
                  {howMuchIsLeft(over, isNew, left)}
                  {over <= 0 && keptUntil && ` Kept until ${dayAndMonth(keptUntil)}.`}
                </p>
              </>
            )}
            {open?.isVague && !isHard && !editing && !arriving && (
              <button
                type="button"
                className={styles.addMore}
                onClick={() => startEditing(open, [today!, ...past].find((day) => day.entries.includes(open))!)}
              >
                Add what was in it
              </button>
            )}
            <p className={styles.note} role="alert">
              {(!editing && note) || (isError && "Your diary isn’t opening right now. Nothing is lost. Reload the page in a moment.")}
            </p>
          </section>

          {isHard ? (
            <Letters letters={letters} stopped={stopped} isMember={left === undefined} follows={follows} />
          ) : (
            <BadgePage
              entry={open}
              asked={askedOpen}
              canWrite={left !== 0}
              isArriving={arriving !== undefined || isLoading}
              isColouring={open !== undefined && open.id === colouringId}
              follows={follows}
              spot={badgeSpot}
              onAnswer={(choice) => open && answer(open, choice)}
              onSkip={() => open && skip(open)}
              onAsk={(now) => {
                if (!open) return;
                setOpenId(open.id);
                setAsked({ ...asked, [open.id]: now });
              }}
              onColoured={() => setColouringId(undefined)}
            />
          )}

          <p className={styles.small}>
            General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.{" "}
            <Link to="/privacy">Privacy policy</Link> <Link to="/health-data">Your health data</Link>
          </p>
        </div>

        {past.length > 0 &&
          (isHard ? (
            // What they wrote then isn't left in front of them.
            <details className={styles.past}>
              <summary>Open the last few days</summary>
              {earlier}
            </details>
          ) : (
            <div className={styles.past}>{earlier}</div>
          ))}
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

/** Claude is slow, or didn't answer. The server goes on asking by itself. */
const isSorting = (days?: Day[]) =>
  days?.some((day) => day.entries.some((entry) => entry.state === "waiting")) ?? false;

/** How signing in ended. The words are in `product/home-and-sign-in.md`. */
function newsFrom({ ending, entries }: ReturnType<typeof useFromGoogle>) {
  switch (ending) {
    case "welcome":
      return entries === 1 ? "Your entry is here." : entries > 1 && `Your ${entries} entries are here.`;
    case "cancelled":
      return "You’re not signed in yet. Everything you wrote is still here.";
    case "taken":
      return "This seat is taken. Ask Zoe for one of your own.";
  }
}

function howMuchIsLeft(over: number, isNew: boolean, left?: number) {
  if (over > 0) return `That’s ${over} ${over === 1 ? "character" : "characters"} over. Try one meal at a time.`;
  if (LONGEST + over > NEAR) return `${-over} ${over === -1 ? "character" : "characters"} left.`;
  if (left === undefined) return "";
  if (isNew && left === 3) return "Three to try, no account needed.";
  return `${left} ${left === 1 ? "entry" : "entries"} left to try.`;
}

function whatWentWrong(error: unknown) {
  if (!(error instanceof Refused)) return "Not saved. Check your connection and try again.";
  // These two show what to do by themselves.
  if (error.why === "trial_full" || error.why === "ticks_missing") return "Not saved.";
  return "Not saved. Try again in a moment.";
}
