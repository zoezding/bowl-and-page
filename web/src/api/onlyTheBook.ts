import { forChapters, readStickers } from "../almanac/together";
import type { Schemas } from "./server";

/** The site without a server: the book, the table and the example week. `npm run build:book` makes it. */
export const isOnlyTheBook = import.meta.env.MODE === "book";

/**
 * Answers like the server does for someone without an account. What is the same for everyone comes from the files
 * that `only-the-book.js` wrote next to the page.
 */
export async function answerFromFiles(address: string, options?: RequestInit): Promise<Response> {
  const [what, id] = address.split("/").slice(2);
  const file = (path: string) => fetch(`/book/${path}.json`, { signal: options?.signal });
  switch (what) {
    case "chapters":
      return file("chapters");
    case "foods":
      // With an id, it asks for what they wrote about that food.
      return id ? Response.json([]) : file("foods");
    case "sections":
    case "animations":
      return file(`${what}/${id}`);
    case "answers": {
      const { badge, choice } = JSON.parse(options!.body as string) as Schemas["NewAnswer"];
      const replies: Record<string, Schemas["AnswerReply"]> = await (await file(`answers/${badge}`)).json();
      return choice && replies[choice] ? Response.json(replies[choice]) : new Response(null, { status: 422 });
    }
    case "session":
      return Response.json({ who: "stranger" } satisfies Schemas["Session"]);
    case "badges": {
      const [chapters, hidden] = await Promise.all([file("chapters"), file("hidden")]);
      const all: Schemas["HiddenBadge"][] = await hidden.json();
      const coloured = forChapters(await chapters.json(), readStickers()).map((badge) => ({
        ...badge,
        hidden: all.find(({ id }) => id === badge.id),
      }));
      return Response.json({ coloured, waiting: [], leftOut: [] } satisfies Schemas["Badges"]);
    }
    default:
      return new Response(null, { status: 404 });
  }
}
