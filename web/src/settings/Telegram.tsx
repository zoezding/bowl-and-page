import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useEffect, useMemo, useState } from "react";
import { Link, Navigate } from "react-router";
import { FAILED, post, remove, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { theirSettings } from "../api/settings";
import { useHeading } from "../frame/heading";
import { usePageLight } from "../frame/PageLight";
import { Top } from "../frame/Top";
import book from "../today/Today.module.css";
import { TwoTicks } from "../today/TwoTicks";
import { MEALS, newTimes, useChange } from "./change";
import { qr, SIZE } from "./qr";
import styles from "./Telegram.module.css";

/** A link works for ten minutes. While the page is open, it gets a new one before that. */
const LINK_LASTS = 9 * 60 * 1000;
/** How often the page asks whether they have pressed Start. */
const ASK_EVERY = 3_000;

/** Only for someone who is signed in, and only once there is a bot. */
export function Telegram() {
  const { data: session, isFetched } = useSession();
  const { data: settings, isError } = useQuery({
    ...theirSettings,
    enabled: session?.who === "member",
    refetchInterval: ({ state }) => state.data?.telegram === "not_connected" && ASK_EVERY,
  });
  if (!isFetched) return null;
  if (session?.who !== "member") return <Navigate to="/" replace />;
  if (settings && !settings.telegram) return <Navigate to="/settings" replace />;
  return <FoldedPaper settings={settings} hasFailed={isError} needsTicks={session.needsTicks ?? false} />;
}

interface Props {
  /** Nothing until the server has said it. */
  settings?: Schemas["Settings"];
  hasFailed: boolean;
  needsTicks: boolean;
}

/** Three steps to connect our bot. After that, what they can send it, and what it asks. */
function FoldedPaper({ settings, hasFailed, needsTicks }: Props) {
  const state = settings?.telegram;
  const heading = useHeading("Telegram");
  usePageLight();
  const queries = useQueryClient();
  const [ticks, setTicks] = useState<Schemas["Start"]>();
  const [isLeaving, setLeaving] = useState(false);
  const [note, setNote] = useState("");
  const connected = state === "connected";
  const isAsking = state === "not_connected" && needsTicks && !ticks;
  const isWaiting = state === "not_connected" && !isAsking;

  const { data, isError, isFetching, refetch } = useQuery({
    queryKey: ["link to Telegram"],
    async queryFn() {
      const made = await post<Schemas["TelegramLink"]>("/api/telegram", { start: ticks }, AbortSignal.timeout(15_000));
      if (ticks) {
        queries.setQueryData<Schemas["Session"]>(
          ["session"], (session) => session && { ...session, needsTicks: undefined },
        );
      }
      return made;
    },
    enabled: isWaiting,
    staleTime: LINK_LASTS,
    refetchInterval: LINK_LASTS,
    // Whoever comes back later gets a new one.
    gcTime: 0,
    networkMode: "always",
    retry: false,
  });
  // The one before stops working as soon as the server has made a new one.
  const link = isFetching || isError ? undefined : data?.link;

  useEffect(() => {
    if (!connected) return;
    // The link is used up, and Today doesn't suggest the bot any more.
    queries.resetQueries({ queryKey: ["link to Telegram"] });
    queries.invalidateQueries({ queryKey: ["session"] });
  }, [connected]);

  async function disconnect() {
    if (isLeaving) return;
    setNote("");
    setLeaving(true);
    try {
      await remove("/api/telegram", AbortSignal.timeout(15_000));
      await queries.invalidateQueries({ queryKey: theirSettings.queryKey });
      heading.current?.focus({ preventScroll: true });
    } catch {
      setNote(FAILED);
    }
    setLeaving(false);
  }

  return (
    <div className={book.desk} data-flat="true">
      <Top />
      <main>
        <div className={`${book.book} ${styles.paper}`}>
          {/* The two halves are only paper. On a phone, the words on them come in another order. */}
          <div className={book.left} />
          <div className={book.right} />

          <div className={styles.start}>
            <Link className={styles.back} to="/settings">
              Settings
            </Link>
            <h1 ref={heading} tabIndex={-1}>
              Telegram
            </h1>
            {state === "not_connected" && <Steps link={link} />}
          </div>

          <div className={styles.now} data-connected={connected}>
            {isAsking && (
              <TwoTicks
                isMember
                busy={false}
                button="Connect Telegram"
                onWrite={(start) => {
                  setTicks(start);
                  heading.current?.focus({ preventScroll: true });
                }}
              />
            )}
            {isWaiting && (
              <>
                <QRCode link={link} />
                <a className={`${book.write} ${styles.open}`} href={link} target="_blank" rel="noreferrer">
                  Open Telegram
                </a>
              </>
            )}
            <div role="status">
              {connected ? (
                <>
                  <h2>Connected</h2>
                  <p>Text the bot what you ate. It writes it here, and tells you which badge it touched.</p>
                </>
              ) : (
                link && <strong>Waiting for you to press Start.</strong>
              )}
            </div>
            {connected && settings && (
              <>
                <Questions settings={settings} setNote={setNote} />
                <button type="button" onClick={disconnect}>
                  Disconnect
                </button>
              </>
            )}
            {isWaiting && (
              <>
                <p>The link works once, for ten minutes.</p>
                {/* After two quick presses the page could show one link while the server knows the other. */}
                <button type="button" onClick={() => refetch({ cancelRefetch: false })}>
                  Make a new link
                </button>
              </>
            )}
            <p className={book.note} role="alert">
              {note || ((hasFailed || (isError && !isFetching)) && FAILED)}
            </p>
          </div>

          <div className={styles.more}>
            {connected && (
              <section>
                <h2>What you can send</h2>
                <dl>
                  <div>
                    <dt>Anything you ate or felt</dt>
                    <dd>It saves your words and tells you which badge they touched.</dd>
                  </div>
                  <div>
                    <dt>/today</dt>
                    <dd>What you’ve written today.</dd>
                  </div>
                  <div>
                    <dt>/week</dt>
                    <dd>The summary of your last week. It also comes by itself on Monday morning.</dd>
                  </div>
                  <div>
                    <dt>/badges</dt>
                    <dd>A link to the cover of the Food Almanac.</dd>
                  </div>
                  <div>
                    <dt>/undo</dt>
                    <dd>Takes back the last thing you wrote today.</dd>
                  </div>
                  <div>
                    <dt>/stop</dt>
                    <dd>Disconnects the chat. Your diary stays here.</dd>
                  </div>
                </dl>
              </section>
            )}
            {state && (
              <section>
                <h3>{connected ? "Who can read the chat" : "Before you connect"}</h3>
                <p>
                  {!connected && "On Mondays, the bot sends you the summary of your week. "}
                  Chats with a bot aren’t end-to-end encrypted. Telegram keeps those messages on its servers. You can
                  disconnect here, or send /stop, and your diary stays on this site.
                </p>
              </section>
            )}
          </div>
        </div>
      </main>
    </div>
  );
}

interface QuestionsProps {
  settings: Schemas["Settings"];
  setNote: (note: string) => void;
}

/** What the bot asks by itself, and when. The times are the ones in Settings. */
function Questions({ settings, setNote }: QuestionsProps) {
  const [changing, change] = useChange(setNote);
  const questions = changing?.questions ?? settings.questions;
  if (settings.pausedSince) {
    return (
      <p>
        Badges, questions and reminders are paused. You can turn them back on in <Link to="/settings">Settings</Link>.
      </p>
    );
  }
  if (!questions) return null;
  const { atMealtimes, meals, afterMeals } = questions;
  const tick = (now: Partial<typeof questions>) => change({ questions: { ...questions, ...now } });

  return (
    <form
      className={styles.questions}
      onBlur={({ currentTarget }) => {
        const mealtimes = atMealtimes && newTimes(currentTarget, settings.mealtimes);
        if (mealtimes) change({ mealtimes });
      }}
    >
      <label>
        <span>
          <strong>Ask me at mealtimes</strong>
          <br />
          Half an hour after the time you set, if you haven’t written.
        </span>
        <input
          type="checkbox"
          checked={atMealtimes}
          onChange={({ target }) => tick({ atMealtimes: target.checked })}
        />
      </label>
      <label>
        <span>
          <strong>Ask me after I eat</strong>
          <br />
          Two hours later: “How did lunch sit?”
        </span>
        <input type="checkbox" checked={afterMeals} onChange={({ target }) => tick({ afterMeals: target.checked })} />
      </label>
      {atMealtimes &&
        MEALS.map((meal) => (
          <div key={meal}>
            <label htmlFor={meal}>{meal}</label>
            <input id={meal} type="time" name={meal} defaultValue={settings.mealtimes[meal]} />
            <input
              type="checkbox"
              aria-label={`Ask about ${meal}`}
              checked={meals.includes(meal)}
              onChange={({ target }) =>
                tick({ meals: MEALS.filter((other) => (other === meal ? target.checked : meals.includes(other))) })
              }
            />
          </div>
        ))}
      {(atMealtimes || afterMeals) && <p>Miss three days and the bot goes quiet on its own.</p>}
    </form>
  );
}

/** The first step is another one on a phone: nobody can scan their own screen. */
const Steps = ({ link }: { link?: string }) => (
  <ol className={styles.steps}>
    <li className={styles.wide}>
      <h2>Scan the code</h2>
      <p>
        Point your phone’s camera at it. On this computer,{" "}
        <a href={link} target="_blank" rel="noreferrer">
          open the link
        </a>{" "}
        instead.
      </p>
    </li>
    <li className={styles.narrow}>
      <h2>Open Telegram</h2>
      <p>Tap the button below. It opens a chat with our bot.</p>
    </li>
    <li>
      <h2>Press Start</h2>
      <p>It’s at the bottom of the chat.</p>
    </li>
    <li>
      <h2>Say what you ate</h2>
      <p>The bot answers “Connected. What did you eat last?” Write back the way you’d text a friend.</p>
    </li>
  </ol>
);

/** With four empty squares around it, as a camera needs them. Empty until there is a link. */
function QRCode({ link }: { link?: string }) {
  const squares = useMemo(
    () => (link ? qr(link) : []).flatMap((row, y) => row.map((isDark, x) => (isDark ? `M${x} ${y}h1v1h-1z` : ""))).join(""),
    [link],
  );
  return (
    <svg className={styles.code} viewBox={`-4 -4 ${SIZE + 8} ${SIZE + 8}`} role="img" aria-label="QR code with the link">
      <path d={squares} />
    </svg>
  );
}
