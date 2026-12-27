import { useQuery } from "@tanstack/react-query";
import { get, type Schemas } from "./server";

/**
 * Who this browser is: nobody we know, someone with an invite, or someone with a diary.
 *
 * A page that waits for this looks at `isFetched`, and not at `isPending`. After a failed try, every part of a
 * page that asks starts another one. `isPending` is true again then, so the page would go, come back and ask
 * again, without an end.
 */
export const useSession = () =>
  useQuery({
    queryKey: ["session"],
    // Home works without the answer, so nobody waits long for it, or for the network to come back.
    queryFn: () => get<Schemas["Session"]>("/api/session", AbortSignal.timeout(3000)),
    networkMode: "always",
    retry: false,
  });
