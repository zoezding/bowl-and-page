import { keepPreviousData, useQuery, useQueryClient } from "@tanstack/react-query";
import { type CSSProperties, useEffect, useRef, useState } from "react";
import { Link, Navigate, useParams } from "react-router";
import example from "../../../content/example-week.json";
import { isOnlyTheBook } from "../api/onlyTheBook";
import { FAILED, get, patch, post, Refused, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { useHeading } from "../frame/heading";
import { usePageLight } from "../frame/PageLight";
import { Top } from "../frame/Top";
import { keepMarks } from "../frame/WithMark";
import { PRINT } from "../paper/Paper";
import { glide } from "../stillness";
import { isDate, weekdayAndDate } from "../today/days";
import { whatWentWrong } from "../today/writing";
import { Badges, Days } from "./Days";
import { daysWith, isTime, nameOfWeek, NO_TIME, SUN, timeAt, type Week as Shown } from "./looking";
import { Sun } from "./Sun";
import styles from "./Week.module.css";

/** The last week that is over, or the one in the address. Whoever isn't signed in sees an example. */
export function Week() {
  const { data: session, isFetched } = useSession();
  const { date } = useParams();
  const isMember = session?.who === "member";
  const isWeek = !date || (isMember && isDate(date));
  usePageLight(NO_TIME);
  const { data, error, isPlaceholderData } = useQuery({
    queryKey: ["week", date ?? "latest"],
    queryFn: () => get<Shown>(`/api/weeks/${date ?? "latest"}`),
    enabled: isMember && isWeek,
    // The old one stays while they turn to another. But nothing is kept once they leave: after a hard day, no
    // cheerful week shows first.
    placeholderData: keepPreviousData,
    gcTime: 0,
    retry: (count, error) => !(error instanceof Refused) && count < 3,
  });

  if (!isFetched) return null;
  // They wrote nothing in that week, or not any more.
  const isNoWeek = date && error instanceof Refused && error.status === 404;
  if (!isWeek || isNoWeek) return <Navigate to="/week" replace />;
  const week = isMember ? data : example;
  return (
    <div
      className={styles.desk}
      onPointerMove={({ pointerType, clientX, currentTarget }) => {
        // From -1 on the left to 1 on the right. The foods shift with it.
        if (pointerType === "mouse") currentTarget.style.setProperty("--pointer", String((clientX / innerWidth - 0.5) * 2));
      }}
    >
      <Top />
      <main className={styles.page} aria-busy={!week && !error}>
        {week && !(error && isPlaceholderData) ? (
          <Paper key={week.days[0]!.date} week={week} session={session} />
        ) : (
          error && <p className={styles.failed}>{FAILED}</p>
        )}
      </main>
    </div>
  );
}

/** What they look at, and where the sun is. */
interface Looking {
  about?: string;
  hour: number;
}

const WHOLE: Looking = { hour: NO_TIME };

function Paper({ week, session }: { week: Shown; session?: Schemas["Session"] }) {
  const { days, weeks, counts, tooFew, notice, headline, stopped } = week;
  const isExample = session?.who !== "member";
  const end = useEnd(!isExample && counts !== undefined, days[0]!.date);
  const name = isExample ? "An example week" : nameOfWeek(days[0]!.date);
  const heading = useHeading(name);
  const [{ about, hour }, look] = useState(WHOLE);
  usePageLight(hour);

  const lookAt = (about: string) => look({ about, hour: isTime(about) ? SUN[about] : NO_TIME });
  /** The second time, the whole week is there again. */
  const pick = (wanted: string) => (wanted === about ? look(WHOLE) : lookAt(wanted));
  // The later it is, the further the shadows lean to the left. At night there is only a lamp.
  const lit = about && isTime(about) ? hour : NO_TIME;
  const isNight = lit > 19;
  const shadows = {
    "--lean": `${isNight ? 8 : Math.min(38, Math.max(-48, (13 - lit) * 7))}deg`,
    "--long": -(isNight ? 0.2 : 0.2 + Math.abs(lit - 13) * 0.025),
  } as CSSProperties;
  const badges = days.flatMap((day) => day.badges);
  const written = isExample ? [] : days.filter(({ entries }) => entries.length > 0);
  const onPaper = written.length === 0 ? [] : [
    { to: `/paper/week/${days[0]!.date}`, name: "This week", state: PRINT },
    ...written.map(({ date }) => ({ to: `/paper/day/${date}`, name: weekdayAndDate(date), state: PRINT })),
  ];

  return (
    <>
      <div className={styles.title}>
        <h1 ref={heading} tabIndex={-1}>
          {name}
        </h1>
        {isExample ? (
          <p>
            This one is made up, so you can see what a week looks like.{" "}
            {session?.canSignIn ? (
              <>
                Yours starts once you{" "}
                <Link to="/sign-in" state={{ from: "/week" }}>
                  sign in
                </Link>
                .
              </>
            ) : (
              !isOnlyTheBook && "Sign-ups open later."
            )}
          </p>
        ) : (
          <div className={styles.menus}>
            <Menu
              name="Earlier weeks"
              short="Earlier"
              links={weeks
                .filter((monday) => monday !== days[0]!.date)
                .map((monday) => ({ to: `/week/${monday}`, name: nameOfWeek(monday) }))}
            />
            {/* A phone has it at the end. */}
            <div className={styles.onlyWide}>
              <Menu name="Save as PDF" links={onPaper} />
            </div>
          </div>
        )}
      </div>

      {counts && (
        <>
          <p className={styles.says}>
            {keepMarks(
              counts.map(({ words, about: one }, i) =>
                one ? (
                  <button key={i} type="button" aria-pressed={one === about} onClick={() => pick(one)}>
                    {words}
                  </button>
                ) : (
                  words
                ),
              ),
            )}
          </p>
          <Sun hour={hour} about={about} onPick={pick} onMove={(hour) => look({ hour, about: timeAt(hour) })} />
          <div className={styles.hint}>
            <p role="status">
              {about ? (
                daysWith(week, about)
              ) : (
                <>
                  Tap a word, and the other days fade. <span>Or move the sun.</span>
                </>
              )}
            </p>
            {about && (
              <button type="button" className={styles.link} onClick={() => look(WHOLE)}>
                <span>See the</span> whole week
              </button>
            )}
          </div>
        </>
      )}
      {tooFew && <p className={styles.tooFew}>{tooFew}</p>}

      <div className={styles.paperOfTheWeek} style={shadows}>
        <Days week={week} about={about} onPick={counts && pick} />
      </div>

      {notice && <Notice notice={notice} date={days[0]!.date} onLook={() => lookAt(notice.about)} />}
      {badges.length > 0 && (
        <section className={styles.coloured} aria-label="Coloured in this week">
          <h2>Coloured in this week</h2>
          <Badges badges={badges} />
        </section>
      )}
      {headline && <Clipping headline={headline} date={days[0]!.date} />}
      <div ref={end} />
      {stopped && (
        <p className={styles.paused}>
          Badges, questions and reminders are paused. You can turn them back on in <Link to="/settings">Settings</Link>.
        </p>
      )}
      <div className={styles.atTheEnd}>
        <Menu name="Save as PDF" links={onPaper} />
      </div>
    </>
  );
}

interface NoticeProps {
  notice: Schemas["WeekNotice"];
  date: string;
  onLook: () => void;
}

/** One question, and all meals behind it. The one of last week can stay in Today. */
function Notice({ notice, date, onLook }: NoticeProps) {
  const [isInToday, setInToday] = useState(notice.inToday);
  const [note, setNote] = useState("");
  const queries = useQueryClient();

  async function keep(wanted: boolean) {
    setInToday(wanted);
    setNote("");
    try {
      const change: Schemas["QuestionChange"] = { inToday: wanted };
      await patch(`/api/weeks/${date}`, change, AbortSignal.timeout(15_000));
    } catch (error) {
      setInToday(!wanted);
      setNote(whatWentWrong(error, wanted ? "Not kept." : "Not taken out."));
      return;
    }
    // So it's there when they turn to Today.
    queries.invalidateQueries({ queryKey: ["days"], refetchType: "all" });
  }

  return (
    <section className={styles.notice} aria-label="To notice next week">
      <h2>To notice next week</h2>
      <p className={styles.question}>{notice.question}</p>
      <p className={styles.from}>{notice.from}</p>
      <div className={styles.keeping}>
        {isInToday !== undefined && (
          <p role="status">
            {isInToday && "It’s in Today until Sunday. "}
            <button type="button" className={isInToday ? styles.link : styles.keep} onClick={() => keep(!isInToday)}>
              {isInToday ? "Take it out" : "Keep it in Today"}
            </button>
          </p>
        )}
        <button type="button" className={styles.link} onClick={onLook}>
          {isTime(notice.about) ? "See those mornings" : "See those meals"}
        </button>
      </div>
      <p className={styles.note} role="alert">
        {note}
      </p>
    </section>
  );
}

/** A made-up headline, with the one question that sees through it. */
function Clipping({ headline, date }: { headline: Schemas["WeekHeadline"]; date: string }) {
  const [isAsked, setAsked] = useState(false);
  const answer = useRef<HTMLParagraphElement>(null);
  const queries = useQueryClient();
  // The button is gone then, and the answer can be longer than the window has room for.
  useEffect(() => {
    answer.current?.focus({ preventScroll: true });
    answer.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [isAsked]);

  async function ask() {
    setAsked(true);
    await post(`/api/weeks/${date}/headline`, {}).catch(() => {});
    // It may bring a hidden badge.
    queries.invalidateQueries({ queryKey: ["badges"], exact: true });
  }

  return (
    <section className={styles.clipping} aria-label="A made-up headline">
      <p>Made up for practice</p>
      <p className={styles.headline}>“{headline.words}”</p>
      {isAsked ? (
        <p ref={answer} tabIndex={-1} className={styles.answer}>
          {headline.answer} <Link to={headline.link.to}>{headline.link.name}</Link>
        </p>
      ) : (
        <button type="button" onClick={ask}>
          {headline.question}
        </button>
      )}
    </section>
  );
}

/** Where the summary ends. Once that was in view for five seconds, they have read it, and the server hears so. */
function useEnd(isOn: boolean, date: string) {
  const end = useRef<HTMLDivElement>(null);
  const queries = useQueryClient();
  useEffect(() => {
    if (!isOn) return;
    let wait: number | undefined;
    const look = new IntersectionObserver(([place]) => {
      clearTimeout(wait);
      if (!place!.isIntersecting) return;
      wait = window.setTimeout(async () => {
        look.disconnect();
        await post(`/api/weeks/${date}`, {}).catch(() => {});
        // It may bring a hidden badge.
        queries.invalidateQueries({ queryKey: ["badges"], exact: true });
      }, 5000);
    });
    look.observe(end.current!);
    return () => {
      look.disconnect();
      clearTimeout(wait);
    };
  }, [isOn, date, queries]);
  return end;
}

interface MenuProps {
  name: string;
  /** On a phone the button beside the name of the week has less room. */
  short?: string;
  links: { to: string; name: string; state?: object }[];
}

/** A button with a list of links under it. Without a link it isn't there. */
function Menu({ name, short, links }: MenuProps) {
  const [isOpen, setOpen] = useState(false);
  const box = useRef<HTMLDivElement>(null);
  const button = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!isOpen) return;
    const press = ({ target }: PointerEvent) => !box.current!.contains(target as Node) && setOpen(false);
    const leave = ({ key }: KeyboardEvent) => {
      if (key !== "Escape") return;
      setOpen(false);
      button.current!.focus();
    };
    addEventListener("pointerdown", press);
    addEventListener("keydown", leave);
    return () => {
      removeEventListener("pointerdown", press);
      removeEventListener("keydown", leave);
    };
  }, [isOpen]);

  if (links.length === 0) return null;
  return (
    <div ref={box} className={styles.menu}>
      <button
        ref={button}
        type="button"
        className={styles.link}
        aria-expanded={isOpen}
        onClick={() => setOpen(!isOpen)}
      >
        {short ? (
          <>
            {short} <span>{name.slice(short.length + 1)}</span>
          </>
        ) : (
          name
        )}
      </button>
      {isOpen && (
        <ul>
          {links.map(({ to, name, state }) => (
            <li key={to}>
              <Link to={to} state={state}>
                {name}
              </Link>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
