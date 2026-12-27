import type { components } from "./schema";

export type Schemas = components["schemas"];
export type AnswerReply = Schemas["AnswerReply"];

/** The server answered, but not with what we asked for. */
export class Refused extends Error {
  /** Only when an entry is refused. */
  why?: Schemas["RefusalReason"];
}

async function send<Reply>(address: string, options?: RequestInit): Promise<Reply> {
  const response = await fetch(address, options);
  if (!response.ok) {
    const refused = new Refused(`${address} answered ${response.status}`);
    refused.why = (await response.json().catch(() => null))?.why;
    throw refused;
  }
  return response.json();
}

export const get = <Reply>(address: string, signal?: AbortSignal) =>
  send<Reply>(address, { signal });

export const post = <Reply>(address: string, body: unknown, signal?: AbortSignal) =>
  send<Reply>(address, {
    signal,
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });

export const answerQuestion = (answer: Schemas["NewAnswer"]) =>
  post<AnswerReply>("/api/answers", answer);
