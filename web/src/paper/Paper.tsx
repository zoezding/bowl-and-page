import { useQuery } from "@tanstack/react-query";
import { type ReactNode, useEffect } from "react";
import { Link, Navigate, useLocation, useNavigate, useParams } from "react-router";
import { FAILED, get, Refused, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { useHeading } from "../frame/heading";
import { inWords, isDate, weekdayAndDate } from "../today/days";
import { nameOfWeek, type Week } from "../week/looking";
import { placesOf, ROWS, type Row } from "./rows";
import styles from "./Paper.module.css";

type Written = Pick<Schemas["WeekEntry"], "words" | "time">;

/** How a link asks for the browser's window to print, right after the page opened. */
export const PRINT = { print: true };

interface OnPaper {
  /** Those with an entry, the first one first. */
  weeks: Week[];
  mealtimes: Schemas["Mealtimes"];
}

async function read(date?: string): Promise<OnPaper> {
  const { mealtimes } = await get<Schemas["Settings"]>("/api/settings");
  const weeks: Week[] = [];
  for (const day of date ? [date] : await everyMonday()) weeks.push(await get<Week>(`/api/weeks/${day}`));
  return { weeks: weeks.filter(({ days }) => days.some(({ entries }) => entries.length > 0)), mealtimes };
}

/** The week that goes on isn't on the server's list yet. */
async function everyMonday() {
  const [today] = await get<Schemas["Day"][]>("/api/days");
  const { days, weeks } = await get<Week>(`/api/weeks/${today!.date}`);
  return [...weeks.toReversed(), days[0]!.date];
}

/** Some of the diary, laid out for paper. The PDF is made by the browser, so it doesn't leave this computer. */
export function Paper({ kind }: { kind: "week" | "day" | "everything" }) {
  const { data: session, isFetched } = useSession();
  const { date } = useParams();
  const isMember = session?.who === "member";
  const isThere = kind === "everything" || (date !== undefined && isDate(date));
  const { data, error } = useQuery({
    queryKey: ["paper", date ?? "everything"],
    queryFn: () => read(date),
    enabled: isMember && isThere,
    gcTime: 0,
    retry: (count, error) => !(error instanceof Refused) && count < 3,
  });

  if (!isFetched) return null;
  if (!isMember) return <Navigate to="/" replace />;
  const days = data?.weeks.flatMap((week) => week.days) ?? [];
  const day = kind === "day" ? days.find((one) => one.date === date) : undefined;
  const isEmpty = data && (kind === "day" ? !day?.entries.length : days.length === 0);
  // Nothing was written then, or not any more.
  if (!isThere || isEmpty || (error instanceof Refused && error.status === 404)) return <Navigate to="/week" replace />;
  if (!data) return <Waiting hasFailed={error !== null}>Getting your entries…</Waiting>;

  const first = days[0]!.date;
  if (day)
    return (
      <Sheet name={`${weekdayAndDate(day.date)}, ${day.date.slice(0, 4)}`} back={`/week/${first}`}>
        <Entries entries={day.entries} />
      </Sheet>
    );
  if (kind === "week")
    return (
      <Sheet name={nameOfWeek(first, true)} back={`/week/${first}`} isWide>
        <WeekOnPaper week={data.weeks[0]!} mealtimes={data.mealtimes} />
      </Sheet>
    );
  return (
    <Sheet name="The whole diary" back="/settings" isWide>
      {data.weeks.map((week) => (
        <section key={week.days[0]!.date} className={styles.week}>
          <h2>{nameOfWeek(week.days[0]!.date, true)}</h2>
          <WeekOnPaper week={week} mealtimes={data.mealtimes} />
        </section>
      ))}
    </Sheet>
  );
}

/** A long diary, or the whole book, takes a few seconds. */
export const Waiting = ({ hasFailed, children }: { hasFailed: boolean; children: ReactNode }) => (
  <p className={styles.waiting}>{hasFailed ? FAILED : children}</p>
);

interface SheetProps {
  /** Browsers suggest it as the name of the file. */
  name: string;
  back: string;
  isWide?: boolean;
  isBook?: boolean;
  children: ReactNode;
}

export function Sheet({ name, back, isWide, isBook, children }: SheetProps) {
  const heading = useHeading(name);
  const { pathname, state } = useLocation();
  const navigate = useNavigate();
  useEffect(() => {
    if (!state?.print) return;
    // Only this once, and not again after a reload.
    navigate(pathname, { replace: true });
    const pictures = [...document.images].map((picture) => picture.decode().catch(() => {}));
    Promise.all([document.fonts.ready, ...pictures]).then(() => print());
  }, []);

  return (
    <div className={styles.page} data-wide={isWide} data-book={isBook}>
      <div className={styles.bar}>
        <Link to={back}>Back</Link>
        <p>Your browser asks where to print. Choose “Save as PDF”.</p>
        <button type="button" onClick={() => print()}>
          Save as PDF
        </button>
      </div>
      <main className={styles.sheet}>
        <h1 ref={heading} tabIndex={-1}>
          {name}
        </h1>
        {children}
        <p className={styles.from}>Written in Bowl &amp; Page, bowlandpage.com</p>
      </main>
    </div>
  );
}

function WeekOnPaper({ week: { days, stopped }, mealtimes }: { week: Week; mealtimes: Schemas["Mealtimes"] }) {
  // In a hard time only their words are here, and nobody should see which meals are missing.
  if (stopped)
    return days
      .filter(({ entries }) => entries.length > 0)
      .map(({ date, entries }) => (
        <section key={date} className={styles.day}>
          <h3>{weekdayAndDate(date)}</h3>
          <Entries entries={entries} />
        </section>
      ));
  const inRow = (entries: Schemas["WeekEntry"][], row: Row) =>
    entries.flatMap((entry) => {
      const time = placesOf(entry, mealtimes).get(row);
      return time ? [{ words: entry.words, time }] : [];
    });
  const isUsed = (row: Row) => days.some(({ entries }) => inRow(entries, row).length > 0);
  return (
    <table className={styles.table}>
      <thead>
        <tr>
          <td />
          {days.map(({ date }) => (
            <th key={date} scope="col">
              {inWords(date, { weekday: "short" })} {inWords(date, { day: "numeric" })}
            </th>
          ))}
        </tr>
      </thead>
      <tbody>
        {ROWS.filter((row) => row !== "also written" || isUsed(row)).map((row) => (
          <tr key={row}>
            <th scope="row">{row}</th>
            {days.map(({ date, entries }) => (
              <td key={date}>
                <Entries entries={inRow(entries, row)} />
              </td>
            ))}
          </tr>
        ))}
      </tbody>
    </table>
  );
}

const Entries = ({ entries }: { entries: Written[] }) => (
  <>
    {entries.map(({ time, words }, i) => (
      <p key={i} className={styles.entry}>
        <time>{time}</time> {words}
      </p>
    ))}
  </>
);
