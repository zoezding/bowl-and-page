import { useQuery, useQueryClient } from "@tanstack/react-query";
import { type FormEvent, useEffect, useLayoutEffect, useRef, useState } from "react";
import { Link, Navigate, useLocation, useNavigate, useNavigationType, useParams } from "react-router";
import { today as dayHere } from "../almanac/stickers";
import { TurningPage } from "../frame/TurningPage";
import { answerQuestion, get, patch, Refused, remove, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { hourNow, hourOf, hourOfLastMeal } from "../frame/hours";
import { usePageLight } from "../frame/PageLight";
import { Top } from "../frame/Top";
import { useFromGoogle } from "../signIn/fromGoogle";
import { rememberedPage } from "../signIn/wayBack";
import { glide, prefersStillness } from "../stillness";
import { type Asked, BadgePage } from "./BadgePage";
import { CameAlong } from "./CameAlong";
import { isInsideAnApp } from "./chatApp";
import { DayBadges } from "./DayBadges";
import { type Change, DayForm } from "./DayForm";
import {
  badgesIn, badgesOf, colourIn, type Day, dayAndMonth, entriesIn, inNumbers, inWords, isDate, opensAt,
  weekdayAndDate, withoutBadges,
} from "./days";
import { EntryForm } from "./EntryForm";
import { Folds } from "./Folds";
import folds from "./Folds.module.css";
import { Foods } from "./Foods";
import { Kept } from "./Kept";
import { Letters } from "./Letters";
import { flyBird, timingOf } from "./motion";
import { NameTag } from "./NameTag";
import { NotSaved } from "./NotSaved";
import { isAboutTheirWords, OwnQuestion } from "./OwnQuestion";
import { passingDay } from "./passing";
import { messageFor } from "./safety";
import { Sentence, sizeFor } from "./Sentence";
import { TelegramLine } from "./TelegramLine";
import styles from "./Today.module.css";
import { TwoTicks } from "./TwoTicks";
import { LONGEST, tooLong, useWriting, whatWentWrong } from "./writing";

type Entry = Schemas["Entry"];

/** From here on, the page says how many characters are left. */
const NEAR = 420;
/** Beef noodle soup with an egg and bok choy */
const EXAMPLE = [{ id: "example", foods: ["noodles", "meat", "eggs", "leafy-greens"] }];
/** How often the page asks whether Claude is done, and for how long. After that, they see it next time. */
const ASK_EVERY = 3_000;
const ASK_FOR = 60_000;

/** Where Home leaves the id of the first entry. */
export const writtenAtTheTable = ["written at the table"];

/**
 * The diary of whoever has an invite, has written something or is signed in. Everyone else goes home. An address can
 * name an earlier day.
 */
export function Today() {
  const { data: session, isFetched } = useSession();
  const page = rememberedPage();
  const { date } = useParams();
  if (!isFetched) return null;
  // Whoever hasn't written anything yet has no earlier day either.
  if (date && (!isDate(date) || session?.who === "guest")) return <Navigate to="/today" replace />;
  // Without an invite, the first entry is written at the table. With one too, once the site is open and this is a chat
  // app: what they write would stay behind there, so Home asks for a real browser.
  const isTooEarly = !session?.seat || (session.isOpen && isInsideAnApp(navigator.userAgent));
  if (session?.who === "guest" && isTooEarly) return <Navigate to="/" replace />;
  switch (session?.who) {
    case "guest":
    case "trial": {
      const { who, left = 0, keptUntil, canSignIn } = session;
      return <Book {...{ left, keptUntil, canSignIn }} isNew={who === "guest"} />;
    }
    case "member":
      // They just signed in, and came from the Food Almanac.
      if (page) return <Navigate to={page} replace />;
      return (
        <Book isNew={session.needsTicks ?? false} seat={session.seat} suggestsTelegram={session.suggestsTelegram} />
      );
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
  /** Whose name is on the first page. On trial it's still nobody's diary. */
  seat?: Schemas["Seat"];
  suggestsTelegram?: boolean;
}

/** On the left what they wrote that day, on the right the badge it brought. Earlier days are folds below. */
function Book({ isNew, left, keptUntil, canSignIn, seat, suggestsTelegram }: Props) {
  const queries = useQueryClient();
  const desk = useRef<HTMLDivElement>(null);
  const bird = useRef<HTMLImageElement>(null);
  const text = useRef<HTMLDivElement>(null);
  const sentenceEnd = useRef<HTMLSpanElement>(null);
  const badgeSpot = useRef<HTMLDivElement>(null);
  const under = useRef<HTMLDivElement>(null);
  const fromGoogle = useFromGoogle();
  const { key: visit, search, state } = useLocation();
  const howWeCame = useNavigationType();
  const navigate = useNavigate();
  /**
   * The day they turned the book to, such as "2026-12-24". "today" stays today after midnight, too. It is in the
   * address, so the way back in the browser turns the paper back.
   */
  const turnedTo = useParams().date ?? ((state as { isToday?: boolean } | null)?.isToday ? "today" : undefined);
  const wanted = turnedTo === "today" ? undefined : turnedTo;
  const heading = useHeading(wanted ? weekdayAndDate(wanted) : "Today");

  /** The first entry is written at the table, and then this page opens with it. */
  const [fromTable] = useState(() => queries.getQueryData<string>(writtenAtTheTable));
  const [hasUnfolded, setUnfolded] = useState(false);
  /** The entry they wrote or edited last, since they turned to this day. */
  const [last, setLast] = useState(fromTable ? { id: fromTable, isNew: true } : undefined);
  /** The sentence that is a form right now. */
  const [editingId, setEditingId] = useState<string>();
  const [editedId, setEditedId] = useState<string>();
  /** How far they are with changing everything on an earlier day at once. */
  const [wholeDay, setWholeDay] = useState<"form" | "saved" | "closed">();
  /** The sentence under their pointer. */
  const [pointedAt, setPointedAt] = useState<string>();
  /** The hour they tapped. The light stays there until they write, or turn to another day. */
  const [tappedHour, setTappedHour] = useState<number>();
  /** The entry they just wrote, or whose badge they tapped. */
  const [openId, setOpenId] = useState(fromTable);
  /** The entry that is being written on the page right now, word by word. */
  const [arrivingId, setArrivingId] = useState(fromTable);
  /** The entry whose badge the pencil is colouring in right now. */
  const [colouringId, setColouringId] = useState<string>();
  /** How far the question of each entry has come. A reload starts it again. */
  const [asked, setAsked] = useState<Record<string, Asked | undefined>>({});

  const askUntil = useRef(Date.now() + ASK_FOR);
  const {
    box, field, words, change, over, write,
    isAsking, setAsking, help, setHelp, notSaved, note, setNote, busy, setBusy,
  } = useWriting({
    isNew,
    onWritten(id) {
      setLast({ id, isNew: true });
      setTappedHour(undefined);
      turnTo(id);
      setArrivingId(id);
      askUntil.current = Date.now() + ASK_FOR;
    },
  });

  // What happens here changes what the book knows, so it asks again.
  useEffect(() => () => queries.removeQueries({ queryKey: ["badges"] }), []);

  // Only once: after a reload it's an entry like any other.
  useEffect(() => {
    if (!fromTable) return;
    queries.removeQueries({ queryKey: writtenAtTheTable });
    heading.current?.focus({ preventScroll: true });
  }, []);

  const { data, isLoading, isError } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Day[]>("/api/days"),
    enabled: !isNew,
    refetchInterval: ({ state }) => isSorting(state.data) && Date.now() < askUntil.current && ASK_EVERY,
  });

  // One of the last few days is here already. Any other one comes when someone opens it.
  const isFurtherBack = wanted !== undefined && data !== undefined && data.every(({ date }) => date !== wanted);
  const further = useQuery({
    queryKey: ["days", wanted],
    queryFn: () => get<Day>(`/api/days/${wanted}`),
    enabled: isFurtherBack,
    refetchInterval: ({ state }) => isSorting(state.data && [state.data]) && Date.now() < askUntil.current && ASK_EVERY,
    retry: (count, error) => !(error instanceof Refused) && count < 3,
  });
  /** Nothing is on that day, or not any more. */
  const isNoDay = isFurtherBack && further.error instanceof Refused && further.error.status === 404;

  // Whatever sounded serious today, the latest first. Two entries can have the same message.
  const messages = data?.flatMap((day) => day.entries.flatMap(({ help }) => help ?? []).reverse());
  const letters = [...new Set([help, ...(messages ?? [])])].filter(Boolean);
  const stopped = data?.[0]?.stopped;
  const isHard = letters.length > 0 || stopped !== undefined;
  // After a wrong answer the server has another question, but it only comes the next time.
  const questions = useRef(new Map<string, Schemas["EntryQuestion"]>()).current;
  const withBadge = (entry: Entry): Entry => {
    if (isHard) return withoutBadges(entry);
    if (!entry.badge) return entry;
    if (!questions.has(entry.id)) questions.set(entry.id, entry.badge.question);
    return { ...entry, badge: { ...entry.badge, question: questions.get(entry.id)! } };
  };
  const withBadges = (day: Day) => ({ ...day, entries: day.entries.map(withBadge) });
  const days = data?.map(withBadges) ?? [];
  const [today, ...latestDays] = days;
  // It joins the others while it is open.
  const past = isFurtherBack ? [...latestDays, withBadges(further.data ?? { date: wanted, entries: [] })] : latestDays;
  // Decided once, so the book never turns by itself when they write or delete something.
  const start = useRef<string>(undefined);
  if (data) start.current ??= opensAt(days, (left === 0 || fromGoogle.ending === "welcome") && !isHard);
  // The day they turned to is gone once its last entry is deleted.
  const openDay = past.find(({ date }) => date === (turnedTo ?? start.current)) ?? today;
  const isPast = openDay !== today;
  const written = (day?: Day) => day?.entries.find(({ id }) => id === last?.id);
  // Last night's dinner is on yesterday. Today shows it this once, because its question comes up here.
  const savedTo = written(openDay) ? undefined : days.find(written);
  const visitor = savedTo && { ...written(savedTo)! };
  const day = openDay && visitor ? { ...openDay, entries: [...openDay.entries, visitor] } : openDay;
  const date = day?.date ?? wanted ?? dayHere();
  const newest = [...(day?.entries ?? [])].reverse();
  const latest = newest.find((entry) => badgesOf(entry).length > 0 || entry.state === "waiting") ?? newest[0];
  const news = last || turnedTo ? undefined : newsFrom(fromGoogle);
  // Right after the first time they sign in, everything in the book is from the trial.
  const isFirstTime = news !== undefined && fromGoogle.ending === "welcome" && entriesIn(days) === fromGoogle.entries;
  const cameAlong = isFirstTime && !openId ? badgesIn(days) : [];
  // On an earlier day, all of its badges stand there until they press one.
  const open = newest.find(({ id }) => id === openId) ?? (isPast || cameAlong.length > 0 ? undefined : latest);
  const isShelf = isPast && !open && cameAlong.length === 0;
  const arriving = newest.find(({ id }) => id === arrivingId);
  const edited = newest.find(({ id }) => id === editedId);
  const askedOpen = open && asked[open.id];
  /** The question that is open. */
  const question =
    open?.badge && (!open.badge.coloured || askedOpen?.isAgain) && !askedOpen?.isSkipped
      ? open.badge.question
      : undefined;
  /** Its answer is one of their words. */
  const ownQuestion = question && isAboutTheirWords(question) ? question : undefined;
  /** Only one thing is asked at a time. It comes back once the badge is coloured in. */
  const kept = isPast || isHard || question || colouringId || news ? undefined : data?.[0]?.kept;
  const isTapping = ownQuestion !== undefined && !arriving;
  /** On its way to the right page. */
  const flying = arriving && badgesOf(arriving).at(-1);
  /** The badge on the right page stands behind its sentence once the pencil is done. */
  const behind = (entry: Entry) => {
    if (isShelf) return [];
    const isDone = entry.badge?.coloured !== undefined && entry.id !== colouringId;
    return badgesOf(entry !== open || isDone ? entry : { ...entry, badge: undefined });
  };

  usePageLight(tappedHour ?? hourOfLastMeal(openDay) ?? hourNow());

  // On a phone, their sentence and the question under it come into view.
  useEffect(() => {
    if (isTapping && openId) under.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [isTapping, openId, askedOpen?.hint]);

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
    if (!flying) {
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

  // Whatever was going on is over once they turn to another day, such as a form or a pencil at work.
  const [shownAt, setShownAt] = useState(turnedTo);
  if (shownAt !== turnedTo) {
    setShownAt(turnedTo);
    setLast(undefined);
    setEditingId(undefined);
    setWholeDay(undefined);
    setTappedHour(undefined);
    setOpenId(undefined);
    setArrivingId(undefined);
    setColouringId(undefined);
    setNote("");
  }
  const cameTo = useRef(turnedTo);
  useEffect(() => {
    if (cameTo.current === turnedTo) return;
    cameTo.current = turnedTo;
    heading.current?.focus({ preventScroll: true });
    // Going back, the browser knows where they were.
    if (howWeCame !== "POP") window.scrollTo(0, 0);
  }, [turnedTo]);

  const backToToday = () => navigate("/today", { state: { isToday: true } });
  const onBack = isPast ? backToToday : undefined;

  // “Today” at the top of the page leads back, too, when the book opened at an earlier day by itself. What Google
  // said leaving the address isn't a visit.
  const cameWith = useRef({ visit, search });
  useEffect(() => {
    const before = cameWith.current;
    const isVisit = visit !== before.visit && search === before.search && howWeCame === "PUSH";
    if (isVisit && turnedTo === undefined && isPast) navigate("/today", { state: { isToday: true }, replace: true });
    cameWith.current = { visit, search };
  }, [visit]);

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
      const coloured = { date: today?.date ?? dayHere(), lesson, sources, learned };
      queries.setQueryData<Day[]>(["days"], (days) => days && colourIn(days, id, badge.id, coloured));
      if (isFurtherBack) {
        queries.setQueryData<Day>(["days", wanted], (day) => day && colourIn([day], id, badge.id, coloured)[0]);
      }
      setColouringId(id);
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
    // A new time can take it to another day, and then this one says so.
    setLast({ id: entry.id, isNew: false });
    await queries.invalidateQueries({ queryKey: ["days"] });
    closeForm();
  }

  /** One after another. What was saved before something went wrong isn't sent again. */
  async function editWholeDay(changes: Change[]) {
    if (busy) return;
    if (changes.length === 0) return setWholeDay("closed");
    // As when they write: before anything else, and without waiting for the server.
    setHelp(changes.map(({ words }) => words && messageFor(words)).find(Boolean) ?? "");
    setNote("");
    setBusy(true);
    let problem = "";
    try {
      for (const { entry, words, clock, isGone } of changes) {
        const address = `/api/entries/${entry.id}`;
        const change: Schemas["EntryChange"] = { words, time: clock ? { day: day!.date, clock } : undefined };
        try {
          await (isGone ? remove(address, AbortSignal.timeout(15_000)) : patch(address, change, AbortSignal.timeout(15_000)));
        } catch (error) {
          // Another tab may have deleted it. Then there is nothing left to change.
          if (!(error instanceof Refused && error.status === 404)) throw error;
        }
      }
    } catch (error) {
      problem = whatWentWrong(error);
    }
    askUntil.current = Date.now() + ASK_FOR;
    await Promise.all(["session", "days"].map((key) => queries.invalidateQueries({ queryKey: [key] })));
    setBusy(false);
    setNote(problem);
    if (!problem) setWholeDay("saved");
  }

  function closeForm() {
    setNote("");
    setEditedId(editingId);
    setEditingId(undefined);
  }

  async function undo(id: string) {
    setNote("");
    try {
      await remove(`/api/entries/${id}`, AbortSignal.timeout(15_000));
    } catch (error) {
      // Another tab may have been faster. Then it's gone, as they wanted.
      if (!(error instanceof Refused && error.status === 404)) {
        return setNote(whatWentWrong(error, editingId ? "Not deleted." : "Not undone."));
      }
    }
    setHelp("");
    setEditingId(undefined);
    setOpenId(undefined);
    // The button they pressed goes away, and the keyboard needs a place to go on from.
    heading.current?.focus({ preventScroll: true });
    await Promise.all(["session", "days"].map((key) => queries.invalidateQueries({ queryKey: [key] })));
  }

  async function takeOut(week: string) {
    setNote("");
    try {
      const change: Schemas["QuestionChange"] = { inToday: false };
      await patch(`/api/weeks/${week}`, change, AbortSignal.timeout(15_000));
    } catch (error) {
      // Since midnight it's from the week before last, or it went with an entry. Then it's out already.
      if (!(error instanceof Refused && error.status === 404)) return setNote(whatWentWrong(error, "Not taken out."));
    }
    queries.setQueryData<Day[]>(["days"], (days) => days?.map((day) => ({ ...day, kept: undefined })));
    // As with “Undo”.
    heading.current?.focus({ preventScroll: true });
  }

  function startEditing(entry: Entry) {
    setNote("");
    if (isPast) return setWholeDay("form");
    setEditedId(undefined);
    setEditingId(entry.id);
  }

  const sentences = day?.entries.map((entry) => entry.id === editingId ? (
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
      stickers={behind(entry)}
      isNew={last?.isNew === true && entry.id === last.id}
      wasEdited={entry === edited}
      onOpen={() => turnTo(entry.id)}
      onUndo={() => undo(entry.id)}
      onEdit={isPast ? undefined : () => startEditing(entry)}
      onPoint={() => setPointedAt(entry.id)}
      onLight={() => setTappedHour(hourOf(entry.time))}
      end={entry === arriving ? sentenceEnd : undefined}
    />
  ));

  const theirs = inNumbers(data ?? []);
  const placeholder = today?.entries.length ? "What else?" : "Beef noodle soup with an egg and bok choy";
  /** Then the foods of that example stand there faintly, unless they have no entry left to write. */
  const isEmpty = (isNew || day?.entries.length === 0) && !isPast && left !== 0;
  /** Where the open day is in the row of folds, counted from the right. */
  const place = [today, ...past].indexOf(openDay);
  const askADoctor = openDay?.entries.find((entry) => entry.askADoctor)?.askADoctor;
  /** They did something, so on a phone the right page comes into view. */
  const follows = openId !== undefined || help !== "";

  if (isNoDay) return <Navigate to="/today" state={{ isToday: true }} replace />;
  return (
    <div
      className={styles.desk}
      ref={desk}
      data-more={past.length > 0}
      data-flat={isHard}
      data-kept={kept !== undefined}
      onPointerMove={({ pointerType, clientX, currentTarget }) => {
        if (pointerType !== "mouse") return;
        // From -1 on the left to 1 on the right. The foods shift with it.
        currentTarget.style.setProperty("--pointer", String((clientX / innerWidth - 0.5) * 2));
      }}
    >
      <Top />
      <main aria-busy={isLoading}>
        <TurningPage
          className={styles.turning}
          part={openDay && -place}
          passing={(part) => passingDay([today!, ...past][-part]!, past.length + part)}
        >
          <div className={styles.book}>
            <section className={styles.left} aria-label={isPast ? "An earlier day" : "Today"}>
              <div className={styles.stage}>
                <h1 ref={heading} tabIndex={-1} className={styles.day}>
                  {inWords(date, { weekday: "long" })}
                </h1>
                <p className={styles.date}>{inWords(date, { dateStyle: "long" })}</p>
                {seat && !isHard && (isNew || day?.isFirst) && <NameTag {...seat} />}
                {/* When something is hard, the paper lies flat and nothing stands on it. */}
                {!isHard &&
                  (isEmpty ? (
                    <Foods entries={EXAMPLE} isFaint />
                  ) : (
                    day && <Foods key={day.date} entries={day.entries} lookedAt={pointedAt ?? open?.id} />
                  ))}
              </div>
              {news && !isLoading && (
                <p className={styles.news} data-good={fromGoogle.ending === "welcome"} role="status">
                  {news}
                </p>
              )}

              {day && wholeDay === "form" && (
                <DayForm
                  entries={day.entries}
                  note={note}
                  busy={busy}
                  onSave={editWholeDay}
                  onClose={() => setWholeDay("closed")}
                />
              )}
              {day && day.entries.length > 0 && wholeDay !== "form" && (
                <div
                  ref={text}
                  className={styles.entries}
                  style={sizeFor(day.entries)}
                  data-asking={isTapping}
                  onPointerLeave={() => setPointedAt(undefined)}
                >
                  {sentences}
                </div>
              )}
              {isPast && day && day.entries.length > 0 && wholeDay !== "form" && (
                <p className={styles.editDay}>
                  <span role="status">{wholeDay === "saved" && "Saved."}</span>
                  {/* After the form, the keyboard goes on from here. */}
                  <button key={wholeDay} type="button" autoFocus={wholeDay !== undefined} onClick={() => setWholeDay("form")}>
                    Edit this day
                  </button>
                </p>
              )}
              {/* Only on a phone. It keeps its place while the badge is still flying. */}
              {open && ownQuestion && (
                <div ref={under} className={styles.under} data-waiting={!isTapping} aria-live="polite">
                  <OwnQuestion question={ownQuestion} hint={askedOpen?.hint} onSkip={() => skip(open)} />
                </div>
              )}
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
              ) : isPast ? null : isAsking ? (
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
                    <div className={styles.grows} data-words={words || placeholder}>
                      <textarea
                        {...field}
                        className={styles.box}
                        aria-label="What did you eat?"
                        aria-describedby="left"
                        placeholder={placeholder}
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
                        change("");
                        box.current?.focus();
                      }}
                    />
                  )}
                  <p id="left" className={styles.count} data-over={over > 0}>
                    {howMuchIsLeft(over, isNew, left)}
                    {over <= 0 && keptUntil && ` Kept until ${dayAndMonth(keptUntil)}.`}
                  </p>
                  {suggestsTelegram && !isHard && !kept && (
                    <TelegramLine onPutAway={() => heading.current?.focus({ preventScroll: true })} />
                  )}
                </>
              )}
              {kept && <Kept question={kept.question} onTakeOut={() => takeOut(kept.week)} />}
              {askADoctor && !isHard && !arriving && wholeDay !== "form" && (
                <p className={styles.advice}>{askADoctor}</p>
              )}
              {open?.isVague && !isHard && !editingId && !arriving && wholeDay !== "form" && (
                <button type="button" className={styles.addMore} onClick={() => startEditing(open)}>
                  Add what was in it
                </button>
              )}
              <p className={styles.note} role="alert">
                {(!editingId && wholeDay !== "form" && note) ||
                  ((isError || further.isError) &&
                    "Your diary isn’t opening right now. Nothing is lost. Reload the page in a moment.")}
              </p>
            </section>

            {/* Where to get help comes before everything, on an earlier day too. They can edit it into something serious. */}
            {isHard ? (
              <Letters {...{ letters, stopped, follows, onBack }} isMember={left === undefined} />
            ) : cameAlong.length > 0 ? (
              <CameAlong badges={cameAlong} onBack={onBack} />
            ) : isShelf ? (
              <DayBadges day={day!} onOpen={turnTo} onBack={backToToday} />
            ) : (
              <BadgePage
                entry={open}
                asked={askedOpen}
                canWrite={left !== 0}
                isArriving={arriving !== undefined || isLoading}
                isColouring={open !== undefined && open.id === colouringId}
                follows={follows}
                wasPressed={open !== undefined && open.id === openId && open.id !== last?.id}
                spot={badgeSpot}
                onAnswer={(choice) => open && answer(open, choice)}
                onSkip={() => open && skip(open)}
                onAsk={(now) => {
                  if (!open) return;
                  setOpenId(open.id);
                  setAsked({ ...asked, [open.id]: now });
                }}
                onColoured={() => setColouringId(undefined)}
                onBack={onBack}
              />
            )}

            <p className={styles.small}>
              General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.{" "}
              <Link to="/privacy">Privacy policy</Link> <Link to="/health-data">Your health data</Link>
            </p>
          </div>
        </TurningPage>

        {today && past.length > 0 &&
          // What they wrote then isn't left in front of them.
          (isHard && !hasUnfolded ? (
            <p className={folds.shut}>
              <button type="button" onClick={() => setUnfolded(true)}>
                Open the last few days
              </button>
            </p>
          ) : (
            <Folds
              today={today}
              past={past}
              openAt={openDay!.date}
              autoFocus={hasUnfolded}
              onTurn={(day) => (day === today ? backToToday() : navigate(`/today/${day.date}`))}
            />
          ))}
      </main>

      {flying && (
        <img
          ref={bird}
          className={styles.bird}
          src={drawingOf(flying.id, flying.coloured ? "colour" : "outline")}
          style={{ width: badgeSpot.current?.offsetWidth }}
          alt=""
        />
      )}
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
  if (over > 0) return tooLong(over);
  if (LONGEST + over > NEAR) return `${-over} ${over === -1 ? "character" : "characters"} left.`;
  if (left === undefined) return "";
  if (isNew && left === 3) return "Three to try, no account needed.";
  return `${left} ${left === 1 ? "entry" : "entries"} left to try.`;
}
