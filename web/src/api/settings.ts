import { queryOptions } from "@tanstack/react-query";
import { get, type Schemas } from "./server";

/** What someone who is signed in finds in Settings. */
export const theirSettings = queryOptions({
  queryKey: ["settings"],
  queryFn: () => get<Schemas["Settings"]>("/api/settings"),
});
