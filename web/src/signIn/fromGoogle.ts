import { useEffect, useState } from "react";
import { useSearchParams } from "react-router";

/**
 * How signing in with Google ended. The server puts it into the address, in `SignInRoutes.swift`. It is
 * said once, so it leaves the address right away.
 */
export function useFromGoogle() {
  const [params, setParams] = useSearchParams();
  const [ending] = useState(() => params.get("google"));

  useEffect(() => {
    if (ending) setParams({}, { replace: true });
  }, []);

  return ending;
}
