import { useQueryClient } from "@tanstack/react-query";
import { useRef, useState } from "react";
import { FAILED, patch, type Schemas } from "../api/server";
import { theirSettings } from "../api/settings";

type Change = Schemas["SettingsChange"];

/** Changes settings, one change after the other, so the last one is the one that stays. */
export function useChange(setNote: (note: string) => void) {
  const queries = useQueryClient();
  const before = useRef<Promise<unknown>>(Promise.resolve());
  /** What is on its way to the server. */
  const [changing, setChanging] = useState<Change>();

  async function change(what: Change) {
    setNote("");
    setChanging(what);
    const sent = before.current.then(() =>
      patch<Schemas["Settings"]>("/api/settings", what, AbortSignal.timeout(15_000)),
    );
    before.current = sent.catch(() => {});
    try {
      queries.setQueryData(theirSettings.queryKey, await sent);
      // Today looks different after most of these.
      queries.removeQueries({ queryKey: ["days"] });
    } catch {
      setNote(FAILED);
    }
    setChanging((latest) => (latest === what ? undefined : latest));
  }

  return [changing, change] as const;
}

export const MEALS = ["breakfast", "lunch", "dinner"] as const;

/** What a form with a time for each meal says. Nothing while one is empty, and when they are as before. */
export function newTimes(form: HTMLFormElement, before: Schemas["Mealtimes"]) {
  const times = Object.fromEntries(new FormData(form)) as Schemas["Mealtimes"];
  const isWhole = MEALS.every((meal) => times[meal]);
  const isNew = MEALS.some((meal) => times[meal] !== before[meal]);
  return isWhole && isNew ? times : undefined;
}
