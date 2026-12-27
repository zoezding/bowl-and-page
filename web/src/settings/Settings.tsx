import { useQuery, useQueryClient } from "@tanstack/react-query";
import { type ReactNode, useMemo, useState } from "react";
import { Link, Navigate, useNavigate } from "react-router";
import { forgetStickers, today } from "../almanac/stickers";
import { FAILED, patch, post, Refused, remove, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { theirSettings } from "../api/settings";
import { useHeading } from "../frame/heading";
import { usePageLight } from "../frame/PageLight";
import { Top } from "../frame/Top";
import { PRINT } from "../paper/Paper";
import { dayAndMonth } from "../today/days";
import { forgetDraft } from "../today/draft";
import book from "../today/Today.module.css";
import styles from "./Settings.module.css";
import { zoneHere, zones } from "./zones";

type Change = Schemas["SettingsChange"];

const MEALS = ["breakfast", "lunch", "dinner"] as const;

const NOTES: Record<Schemas["HealthNote"], string> = {
  pregnancy: "Pregnancy",
  allergy: "An allergy",
  diabetes: "Diabetes",
  kidney_disease: "Kidney disease",
  blood_sugar_medicine: "Medicine for blood sugar",
  blood_pressure_medicine: "Medicine for blood pressure",
  blood_thinner: "Medicine for blood clots",
};

/** Only for someone who is signed in. */
export function Settings() {
  const { data: session, isFetched } = useSession();
  if (!isFetched) return null;
  return session?.who === "member" ? <FoldedPaper /> : <Navigate to="/" replace />;
}

/** The account, what the diary goes by, and the two ways to leave. */
function FoldedPaper() {
  const heading = useHeading("Settings");
  usePageLight();
  const { data: settings } = useQuery(theirSettings);
  const queries = useQueryClient();
  const navigate = useNavigate();
  const [note, setNote] = useState("");
  /** What is on its way to the server. */
  const [changing, setChanging] = useState<Change>();
  /** Until when badges were stopped, before they turned them on just now. */
  const [pausedBefore, setPausedBefore] = useState<string>();
  /** Before the first press on Delete it is undefined, so nothing takes the focus. */
  const [isAsking, setAsking] = useState<boolean>();
  const [isLeaving, setLeaving] = useState(false);

  async function change(what: Change) {
    setNote("");
    setChanging(what);
    try {
      const now = await patch<Schemas["Settings"]>("/api/settings", what, AbortSignal.timeout(15_000));
      queries.setQueryData(theirSettings.queryKey, now);
      // Today looks different after most of these.
      queries.removeQueries({ queryKey: ["days"] });
    } catch {
      setNote(FAILED);
    }
    setChanging(undefined);
  }

  /** Whoever uses this computer next finds nothing of the diary, also not by going back. */
  function leaveTo(page: string) {
    forgetDraft();
    queries.clear();
    navigate(page, { replace: true });
  }

  async function signOut() {
    setNote("");
    try {
      await post("/auth/logout", {}, AbortSignal.timeout(15_000));
      leaveTo("/sign-in");
    } catch {
      setNote("You’re still signed in. Check your connection and try again.");
    }
  }

  async function deleteEverything() {
    setNote("");
    setLeaving(true);
    try {
      await remove("/api/account", AbortSignal.timeout(15_000));
    } catch (error) {
      // Our answer may have been lost before. Then it's gone, as they wanted.
      if (!(error instanceof Refused && error.status === 404)) {
        setNote(FAILED);
        setLeaving(false);
        return;
      }
    }
    forgetStickers();
    leaveTo("/");
  }

  return (
    <>
      <div className={book.desk} data-flat="true">
        <Top />
        <main>
          <div className={`${book.book} ${styles.paper}`}>
            <div className={`${book.left} ${styles.half}`}>
              <h1 ref={heading} tabIndex={-1} className={book.day}>
                Settings
              </h1>
              {settings?.pausedSince ? (
                <Row name="Badges, questions and reminders" text={`Paused since ${dayOf(settings.pausedSince)}.`}>
                  <button
                    className={styles.button}
                    type="button"
                    onClick={() => {
                      setPausedBefore(settings.pausedSince);
                      change({ badgesOn: true });
                    }}
                  >
                    Turn back on
                  </button>
                </Row>
              ) : (
                pausedBefore && (
                  <Row name="Badges, questions and reminders" text="Back on from your next entry.">
                    <button className={styles.button} type="button" onClick={() => change({ pausedSince: pausedBefore })}>
                      Undo
                    </button>
                  </Row>
                )
              )}
              <Row name="Google account" text={settings?.email}>
                <button className={styles.button} type="button" onClick={signOut}>
                  Sign out
                </button>
              </Row>
              {settings?.timeZone && (
                <TimeZone
                  zone={changing?.timeZone ?? settings.timeZone}
                  onChange={(timeZone) => change({ timeZone })}
                />
              )}
              {settings?.telegram && (
                <Row name="Telegram" text={settings.telegram === "connected" ? "Connected." : "Not connected."}>
                  <Link className={styles.button} to="/settings/telegram">
                    {settings.telegram === "connected" ? "Open" : "Connect Telegram"}
                  </Link>
                </Row>
              )}
              {settings && (
                <Row name="Mealtimes" text="If you only write “lunch”, this is when it was.">
                  {/* All three at once, so two quick changes can't undo each other. */}
                  <form
                    className={styles.times}
                    onBlur={({ currentTarget }) => {
                      const mealtimes = Object.fromEntries(new FormData(currentTarget)) as Schemas["Mealtimes"];
                      const isWhole = MEALS.every((meal) => mealtimes[meal]);
                      const isNew = MEALS.some((meal) => mealtimes[meal] !== settings.mealtimes[meal]);
                      if (isWhole && isNew) change({ mealtimes });
                    }}
                  >
                    {MEALS.map((meal) => (
                      <label key={meal}>
                        {meal}
                        <input type="time" name={meal} defaultValue={settings.mealtimes[meal]} />
                      </label>
                    ))}
                  </form>
                </Row>
              )}
            </div>

            <div className={`${book.right} ${styles.half}`}>
              {settings && settings.remembered.length > 0 && (
                <Row
                  name="What we remember"
                  text="You mentioned this, so some questions stick to general examples."
                >
                  <ul className={styles.remembered}>
                    {settings.remembered.map((about) => (
                      <li key={about}>
                        {NOTES[about]}
                        <button
                          className={styles.button}
                          type="button"
                          aria-label={`Forget: ${NOTES[about]}`}
                          onClick={() => change({ forget: about })}
                        >
                          Forget
                        </button>
                      </li>
                    ))}
                  </ul>
                </Row>
              )}
              <Row
                name="Export"
                text={
                  <>
                    If you lose your Google account, we can’t find your diary for you. Save a copy now and then. To read
                    or print it, <Link to="/paper/everything" state={PRINT}>save it as a PDF</Link>.
                  </>
                }
              >
                <a className={styles.button} href="/api/export" download={`bowl-and-page-${today()}.json`}>
                  Export everything
                </a>
              </Row>
              {isAsking ? (
                <div className={styles.row} role="group" aria-labelledby="sure">
                  <p id="sure">
                    <strong>{sure(settings?.entries)}</strong> This can’t be undone.
                  </p>
                  <div className={styles.answers}>
                    <button className={styles.button} type="button" disabled={isLeaving} onClick={deleteEverything}>
                      Delete everything
                    </button>
                    <button className={styles.button} type="button" autoFocus onClick={() => setAsking(false)}>
                      Keep my diary
                    </button>
                  </div>
                </div>
              ) : (
                <Row name="Delete account" text="Removes your account and every entry. It can’t be undone.">
                  <button
                    className={styles.button}
                    type="button"
                    autoFocus={isAsking === false}
                    onClick={() => setAsking(true)}
                  >
                    Delete
                  </button>
                </Row>
              )}
            </div>

            <p className={styles.edge}>{settings?.begunOn && `Begun ${dayAndMonth(settings.begunOn)}`}</p>
          </div>
        </main>
      </div>
      {/* It stays in view, wherever they pressed. */}
      <p className={styles.note} role="alert">
        {note}
      </p>
    </>
  );
}

function TimeZone({ zone, onChange }: { zone: string; onChange: (zone: string) => void }) {
  const all = useMemo(() => zones(zone), [zone]);
  const here = all.find(({ id }) => id === zoneHere)?.name;
  return (
    <Row
      name="Time zone"
      text={zone === zoneHere || !here ? "Set from your browser." : `Your browser is in ${here}.`}
    >
      <select
        className={styles.button}
        aria-label="Time zone"
        value={zone}
        onChange={(event) => onChange(event.target.value)}
      >
        {all.map(({ id, name }) => (
          <option key={id} value={id}>
            {name}
          </option>
        ))}
      </select>
    </Row>
  );
}

interface RowProps {
  name: string;
  text?: ReactNode;
  children: ReactNode;
}

/** What they press goes below the words when it doesn't fit beside them. */
const Row = ({ name, text, children }: RowProps) => (
  <div className={styles.row}>
    <div>
      <h2>{name}</h2>
      <p>{text}</p>
    </div>
    {children}
  </div>
);

/** A moment, such as "January 7" where this browser is. */
const dayOf = (moment: string) =>
  new Date(moment).toLocaleDateString("en-US", { month: "long", day: "numeric" });

/** The words are in `product/home-and-sign-in.md`. */
function sure(entries?: number) {
  if (entries === 0) return "Delete your diary?";
  if (entries === 1) return "Delete your diary and its one entry?";
  return `Delete your diary and all ${entries ?? ""} entries?`.replace("  ", " ");
}
