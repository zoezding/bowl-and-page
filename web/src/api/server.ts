import { answerFromFiles, isOnlyTheBook } from "./onlyTheBook";
import type { components } from "./schema";

export type Schemas = components["schemas"];
export type AnswerReply = Schemas["AnswerReply"];

/** When something they pressed didn't work. */
export const FAILED = "That didn’t work. Check your connection and try again.";

/** The server answered, but not with what we asked for. */
export class Refused extends Error {
  status?: number;
  /** Only when an entry is refused. */
  why?: Schemas["RefusalReason"];
}

async function send<Reply>(address: string, options?: RequestInit): Promise<Reply> {
  const response = await (isOnlyTheBook ? answerFromFiles : fetch)(address, options);
  if (!response.ok) {
    const refused = new Refused(`${address} answered ${response.status}`);
    refused.status = response.status;
    refused.why = (await response.json().catch(() => null))?.why;
    throw refused;
  }
  // 204: it worked, and there is nothing more to say.
  return response.status === 204 ? (undefined as Reply) : response.json();
}

export const get = <Reply>(address: string, signal?: AbortSignal) =>
  send<Reply>(address, { signal });

const sendBody = (method: string, keepalive = false) => <Reply>(address: string, body: unknown, signal?: AbortSignal) =>
  send<Reply>(address, {
    signal,
    method,
    keepalive,
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });

export const post = sendBody("POST");
export const patch = sendBody("PATCH");
/** Arrives too when they leave the page or close the tab right after it. */
export const patchOnTheWayOut = sendBody("PATCH", true);

export const remove = (address: string, signal?: AbortSignal) =>
  send<void>(address, { signal, method: "DELETE" });

export const answerQuestion = (answer: Schemas["NewAnswer"]) =>
  post<AnswerReply>("/api/answers", answer);
