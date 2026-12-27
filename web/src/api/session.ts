import { useQuery } from "@tanstack/react-query";
import { get, type Schemas } from "./server";

/** Who this browser is: nobody we know, someone with an invite, or someone with a diary. */
export const useSession = () =>
  useQuery({
    queryKey: ["session"],
    // Home works without the answer, so nobody waits long for it, or for the network to come back.
    queryFn: () => get<Schemas["Session"]>("/api/session", AbortSignal.timeout(3000)),
    networkMode: "always",
    retry: false,
  });
