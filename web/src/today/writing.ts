import { useQueryClient } from "@tanstack/react-query";
import { type ChangeEvent, type KeyboardEvent, useRef, useState } from "react";
import { post, Refused, type Schemas } from "../api/server";
import { useDraft } from "./draft";
import { messageFor } from "./safety";

export const LONGEST = 500;

interface Options {
  /** They haven't written anything yet, so the two ticks come first. */
  isNew: boolean;
  /** Their words are an entry now. Not called when it isn't for the diary. */
  onWritten: (id: string) => void;
}

/**
 * The way from the box to an entry. The table on Home and the page of today share it, so on both of them
 * someone in danger hears where to get help first, and nothing is sent before the two ticks.
 */
export function useWriting({ isNew, onWritten }: Options) {
  const queries = useQueryClient();
  const box = useRef<HTMLTextAreaElement>(null);
  const [draft, setDraft] = useDraft();
  const [isAsking, setAsking] = useState(false);
  const [hasTicked, setTicked] = useState(false);
  const [help, setHelp] = useState("");
  const [notSaved, setNotSaved] = useState<Schemas["NotSaved"]>();
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  const over = draft.words.trim().length - LONGEST;

  function change(words: string) {
    setDraft({ words });
    setNotSaved(undefined);
  }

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
    if (isNew && !hasTicked && !start) {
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
      setTicked(true);
      setAsking(false);
      setNotSaved(written.notSaved);
      // Without an entry their words stay in the box, and they stay at the table. With a diary, Home leads on.
      if (written.notSaved) return;
      setDraft({ words: "" });
      onWritten(id);
      putKeyboardAway();
      const { left, keptUntil } = written;
      queries.setQueryData<Schemas["Session"]>(["session"], (before) => ({
        who: keptUntil ? "trial" : "member",
        seat: before?.seat,
        left,
        keptUntil,
        canSignIn: before?.canSignIn,
        isOpen: before?.isOpen,
        suggestsTelegram: before?.suggestsTelegram,
      }));
      await queries.invalidateQueries({ queryKey: ["days"] });
    } catch (error) {
      setNote(whatWentWrong(error));
      // The server knows more than this page, such as that another phone wrote the third entry.
      if (error instanceof Refused) {
        setTicked(false);
        // Back to the box, where their words are.
        if (error.why === "full_today") setAsking(false);
        await queries.invalidateQueries({ queryKey: ["session"] });
      }
    } finally {
      setBusy(false);
    }
  }

  /** It covers the question on a phone. */
  function putKeyboardAway() {
    if (matchMedia("(pointer: coarse)").matches) box.current?.blur();
  }

  /** For the box itself, on either page. */
  const field = {
    ref: box,
    rows: 1,
    value: draft.words,
    readOnly: busy,
    onChange: (event: ChangeEvent<HTMLTextAreaElement>) => change(event.target.value),
    onKeyDown: (event: KeyboardEvent) => {
      if (event.key === "Enter" && !event.shiftKey && !isPicking(event)) {
        event.preventDefault();
        write();
      }
    },
  };

  return {
    box, field, words: draft.words, change, over, write,
    isAsking, setAsking, help, setHelp, notSaved, note, setNote, busy, setBusy,
  };
}

/**
 * While someone types Chinese or Japanese, Enter picks a word, and Escape puts it away. For Safari that word is
 * finished before the key is down, so there only the old number of the key tells.
 */
export const isPicking = ({ nativeEvent, keyCode }: KeyboardEvent) => nativeEvent.isComposing || keyCode === 229;

export const tooLong = (over: number) =>
  `That’s ${over} ${over === 1 ? "character" : "characters"} over. Try one meal at a time.`;

export function whatWentWrong(error: unknown, what = "Not saved.") {
  if (!(error instanceof Refused)) return `${what} Check your connection and try again.`;
  // Once the site is open to everyone, only so many people can start in one day.
  if (error.why === "full_today") return `${what} We’re full for today. Try again tomorrow.`;
  // These two show what to do by themselves.
  if (error.why === "trial_full" || error.why === "ticks_missing") return what;
  return `${what} Try again in a moment.`;
}
