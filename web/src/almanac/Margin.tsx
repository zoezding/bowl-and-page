import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useEffect, useEffectEvent, useRef, useState } from "react";
import { get, patchOnTheWayOut, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { glide } from "../stillness";
import { Letter } from "../today/Letters";
import { messageFor } from "../today/safety";
import styles from "./Almanac.module.css";

type Margin = Schemas["Margin"];

const LONGEST = 500;

/** It starts like the one of the badges, because a new entry changes both. */
const keyOf = (section: string) => ["badges", "margin", section];

/** Words that aren't saved yet wait here while they turn the page. Signing out empties it. */
const unsavedOf = (section: string) => ["unsaved", section];

/** What is only theirs on a page of the book. Without an account there is nothing, so nobody asks. */
export const useMargin = (section: string) =>
  useQuery({
    queryKey: keyOf(section),
    queryFn: () => get<Margin>(`/api/margins/${section}`),
    enabled: useSession().data?.who === "member",
    staleTime: 60_000,
    networkMode: "always",
    retry: false,
  });

function useSave(section: string) {
  const queries = useQueryClient();
  return async (note: string) => {
    queries.setQueryDefaults(["unsaved"], { gcTime: Infinity });
    queries.setQueryData(unsavedOf(section), note);
    await patchOnTheWayOut(`/api/margins/${section}`, { note } satisfies Schemas["MarginChange"]);
    if (queries.getQueryData(unsavedOf(section)) === note) queries.removeQueries({ queryKey: unsavedOf(section) });
    // An older answer that is still on its way doesn't know this note.
    await queries.cancelQueries({ queryKey: keyOf(section) });
    queries.setQueryData<Margin>(keyOf(section), (margin) => margin && { ...margin, note });
    // It may bring a hidden badge. The next page asks, so not every pause does.
    queries.invalidateQueries({ queryKey: ["badges"], exact: true, refetchType: "none" });
  };
}

interface Props {
  section: string;
  /** What to think about. Most sections have nothing. */
  question?: string;
  /** What the server has. Missing until it answers. */
  note?: string;
}

/** Room to write in the margin. It saves by itself, and only says so when that doesn't work. */
export function Note({ section, question, note }: Props) {
  const save = useSave(section);
  const queries = useQueryClient();
  /** What they wrote since the last time it was saved. */
  const [draft, setDraft] = useState(() => queries.getQueryData<string>(unsavedOf(section)));
  /** On its way to the server. */
  const [sending, setSending] = useState<string>();
  const [failures, setFailures] = useState(0);
  const words = draft ?? note ?? "";

  /** Where they last paused. */
  const [rested, setRested] = useState<string>();
  // A note never goes to Claude. The page looks for these words itself, and needs no network for it.
  const help = messageFor(rested ?? note ?? "");
  const box = useRef<HTMLTextAreaElement>(null);
  const letter = useRef<HTMLDivElement>(null);
  const hasPaused = rested !== undefined;
  useEffect(() => {
    if (!help || !hasPaused) return;
    // On a phone, the keyboard would cover it.
    if (matchMedia("(pointer: coarse)").matches) box.current?.blur();
    letter.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [help, hasPaused]);

  async function send() {
    if (draft === undefined || sending !== undefined) return;
    setRested(draft);
    setSending(draft);
    try {
      await save(draft);
      setFailures(0);
      // They may have written more by now.
      setDraft((now) => (now === draft ? undefined : now));
    } catch {
      setFailures(failures + 1);
    } finally {
      setSending(undefined);
    }
  }

  // After a short pause. When it doesn't work, it tries again by itself, and less and less often.
  const sendNow = useEffectEvent(send);
  const isHere = note !== undefined;
  useEffect(() => {
    if (draft === undefined || sending !== undefined || !isHere) return;
    const wait = setTimeout(sendNow, Math.min(800 * 3 ** failures, 60_000));
    return () => clearTimeout(wait);
  }, [draft, sending, failures, isHere]);

  // They turn the page, or go to another tab and may never come back.
  const leave = useEffectEvent(() => {
    if (draft !== undefined && draft !== sending) save(draft).catch(() => {});
  });
  useEffect(() => {
    const hide = () => document.visibilityState === "hidden" && sendNow();
    document.addEventListener("visibilitychange", hide);
    return () => {
      document.removeEventListener("visibilitychange", hide);
      leave();
    };
  }, []);

  return (
    <>
      {help ? (
        <div ref={letter} className={styles.letter} role="alert">
          <Letter words={help} />
        </div>
      ) : (
        question && (
          <label className={styles.nudge} htmlFor="note">
            {question}
          </label>
        )
      )}
      <div className={styles.grows} data-words={words} data-waiting={!isHere}>
        <textarea
          ref={box}
          id="note"
          className={styles.own}
          aria-label={question && !help ? undefined : "Write in the margin"}
          placeholder="Write in the margin"
          rows={2}
          maxLength={LONGEST}
          value={words}
          disabled={!isHere}
          onChange={(event) => setDraft(event.target.value)}
          onBlur={send}
        />
      </div>
      <p className={styles.unsaved} role="status">
        {failures > 0 && "Not saved yet. Check your connection."}
      </p>
    </>
  );
}
