import { useEffect, useState } from "react";
import { useSearchParams } from "react-router";

/**
 * How signing in with Google ended. The server puts it into the address, in `SignInRoutes.swift`. It is
 * said once, so it leaves the address right away.
 */
export function useFromGoogle() {
  const [params, setParams] = useSearchParams();
  const [news] = useState(() => ({
    ending: params.get("google"),
    /** How many came from the trial. They may have a diary already, with many more. */
    entries: Number(params.get("entries")) || 0,
  }));

  useEffect(() => {
    if (news.ending) setParams({}, { replace: true });
  }, []);

  return news;
}
