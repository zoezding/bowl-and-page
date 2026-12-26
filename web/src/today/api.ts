import type { components } from "../api/schema";

type Schemas = components["schemas"];
export type EntryReply = Schemas["EntryReply"];
export type FoundBadge = Schemas["FoundBadge"];
export type FoundFood = Schemas["FoundFood"];
export type AnswerReply = Schemas["AnswerReply"];

async function post<Reply>(address: string, body: unknown): Promise<Reply> {
  const response = await fetch(address, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${address} answered ${response.status}`);
  return response.json();
}

export const writeEntry = (entry: Schemas["NewEntry"]) => post<EntryReply>("/api/entries", entry);

export const answerQuestion = (answer: Schemas["NewAnswer"]) =>
  post<AnswerReply>("/api/answers", answer);
