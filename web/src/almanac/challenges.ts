import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { get, post, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { dateOf } from "./stickers";

// How far someone is with the challenge of each chapter, and which stamps they have. The server keeps
// it, so another device goes on at the same place. Only someone who is signed in has any.

export type Challenge = Schemas["Challenge"];

/** Four right out of five earn the stamp. */
export const isEnough = (right: boolean[]) => right.filter(Boolean).length >= 4;

/** Readers count chapters from 1. */
export const addressOfChallenge = (chapter: number) => `/almanac/chapters/${chapter + 1}/challenge`;
/** Where a stamp waits that they earned and haven't pressed yet. */
export const addressOfStamp = (chapter: number) => `/almanac/chapters/${chapter + 1}/stamp`;

/** "January 11, 2027" */
export const inFull = (day: string) =>
  dateOf(day).toLocaleDateString("en-US", { year: "numeric", month: "long", day: "numeric" });

/** The one of a chapter. */
export function useChallenge(chapter: number) {
  const { data: session, isFetched } = useSession();
  const isMember = session?.who === "member";
  const { data, isPending, isError, refetch } = useQuery({
    queryKey: ["challenges"],
    queryFn: () => get<Challenge[]>("/api/challenges", AbortSignal.timeout(5000)),
    enabled: isMember,
    // Turning pages doesn't ask every time.
    staleTime: 60_000,
    networkMode: "always",
    retry: false,
  });
  return {
    /** They can take it. */
    isOpen: isMember && data !== undefined,
    isPending: !isFetched || (isMember && isPending),
    hasFailed: isError && !data,
    tryAgain: () => void refetch(),
    challenge: data?.find((one) => one.chapter === chapter),
  };
}

/** What the server answered is how it stands now. */
export function useKeepChallenge() {
  const queries = useQueryClient();
  return async (challenge: Challenge) => {
    // An older answer that is still on its way doesn't know this one.
    await queries.cancelQueries({ queryKey: ["challenges"] });
    queries.setQueryData<Challenge[]>(["challenges"], (before = []) => [
      ...before.filter((one) => one.chapter !== challenge.chapter),
      challenge,
    ]);
  };
}

/** Starts one with five new questions. */
export function useStartChallenge(chapter: number) {
  const keep = useKeepChallenge();
  const [hasFailed, setFailed] = useState(false);
  const [isBusy, setBusy] = useState(false);
  return {
    hasFailed,
    /** True once there is a question. */
    start: async () => {
      if (isBusy) return false;
      setBusy(true);
      setFailed(false);
      try {
        const address = `/api/challenges/${chapter}`;
        await keep(await post<Challenge>(address, undefined, AbortSignal.timeout(15_000)));
        return true;
      } catch {
        setFailed(true);
        return false;
      } finally {
        setBusy(false);
      }
    },
  };
}
