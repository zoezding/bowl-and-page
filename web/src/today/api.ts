import { post, type Schemas } from "../api/server";

export type EntryReply = Schemas["FirstBadgeReply"];
export type FoundBadge = Schemas["FoundBadge"];
export type FoundFood = Schemas["FoundFood"];

export const writeEntry = (entry: Schemas["FirstBadgeEntry"]) =>
  post<EntryReply>("/api/first-badge", entry);
