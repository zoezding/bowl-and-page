import { post, type Schemas } from "../api/server";

export type EntryReply = Schemas["EntryReply"];
export type FoundBadge = Schemas["FoundBadge"];
export type FoundFood = Schemas["FoundFood"];

export const writeEntry = (entry: Schemas["NewEntry"]) => post<EntryReply>("/api/entries", entry);
