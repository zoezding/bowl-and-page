import type { components } from "./schema";

export type Schemas = components["schemas"];
export type AnswerReply = Schemas["AnswerReply"];

async function send<Reply>(address: string, options?: RequestInit): Promise<Reply> {
  const response = await fetch(address, options);
  if (!response.ok) throw new Error(`${address} answered ${response.status}`);
  return response.json();
}

export const get = <Reply>(address: string, signal?: AbortSignal) =>
  send<Reply>(address, { signal });

export const post = <Reply>(address: string, body: unknown) =>
  send<Reply>(address, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });

export const answerQuestion = (answer: Schemas["NewAnswer"]) =>
  post<AnswerReply>("/api/answers", answer);
