import { useEffect, useState } from "react";
import { get, type Schemas } from "../api/server";

export type Chapter = Schemas["Chapter"];
export type Section = Schemas["Section"];
export type Mat = Schemas["Mat"];
export type Food = Schemas["Food"];
export type Animation = Schemas["Animation"];

// The book is the same for everyone, so each page of it is only asked for once.
const pages = new Map<string, Promise<unknown>>();
/** Those that have arrived. A page that is here already shows at once, also while the paper turns. */
const arrived = new Map<string, unknown>();

function read<Page>(address: string): Promise<Page> {
  let page = pages.get(address);
  if (!page) {
    page = get<Page>(address);
    pages.set(address, page);
    page.then(
      (page) => arrived.set(address, page),
      // Ask again next time.
      () => pages.delete(address),
    );
  }
  return page as Promise<Page>;
}

/** Readers count chapters from 1. */
export const addressOfChapter = (number: number) => `/almanac/chapters/${number + 1}`;
export const addressOfSection = (id: string) => `/almanac/${id}`;
/** Where the book ends, after its last section. */
export const LAST_PAGE = "the-last-page";
export const addressOfFood = (id: string) => `/almanac/foods/${id}`;

/** Reads the sections of a chapter ahead, so turning a page doesn't wait. */
export const readAhead = (chapter: Chapter) =>
  chapter.sections.forEach(({ id }) => read(`/api/sections/${id}`).catch(() => {}));

/** The same for what every page of the book needs. */
export const readContentsAhead = () =>
  ["/api/chapters", "/api/foods"].forEach((address) => read(address).catch(() => {}));

/** All of it at once, for the book on paper. */
export async function readWholeBook() {
  const [chapters, foods] = await Promise.all([read<Chapter[]>("/api/chapters"), read<Food[]>("/api/foods")]);
  const ids = chapters.flatMap(({ sections }) => sections.map(({ id }) => id));
  const sections = await Promise.all(ids.map((id) => read<Section>(`/api/sections/${id}`)));
  return { chapters, foods, sections: new Map(sections.map((section) => [section.id, section])) };
}

export const useChapters = () => usePage<Chapter[]>("/api/chapters");
/** What a badge says while it acts, and what is written in its picture. */
export const useAnimation = (id: string) =>
  usePage<Animation>(`/api/animations/${id}`);
export const useFoods = () => usePage<Food[]>("/api/foods");
export const useSection = (id: string) => usePage<Section>(`/api/sections/${id}`);

function usePage<Page>(address: string) {
  const [page, setPage] = useState<Page | null>(() => (arrived.get(address) as Page) ?? null);
  const [hasFailed, setFailed] = useState(false);
  const [tries, setTries] = useState(0);

  useEffect(() => {
    let wanted = true;
    setFailed(false);
    read<Page>(address).then(
      (page) => wanted && setPage(page),
      () => wanted && setFailed(true),
    );
    return () => {
      wanted = false;
    };
  }, [address, tries]);

  return { page, hasFailed, tryAgain: () => setTries((count) => count + 1) };
}
