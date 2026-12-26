import { useEffect, useState } from "react";
import { get, type Schemas } from "../api/server";

export type Chapter = Schemas["Chapter"];
export type Section = Schemas["Section"];
export type Mat = Schemas["Mat"];
export type Food = Schemas["Food"];

// The book is the same for everyone, so each page of it is only asked for once.
const pages = new Map<string, Promise<unknown>>();

function read<Page>(address: string): Promise<Page> {
  let page = pages.get(address);
  if (!page) {
    page = get<Page>(address);
    pages.set(address, page);
    // Ask again next time.
    page.catch(() => pages.delete(address));
  }
  return page as Promise<Page>;
}

/** Readers count chapters from 1. */
export const addressOfChapter = (number: number) => `/almanac/chapters/${number + 1}`;
export const addressOfSection = (id: string) => `/almanac/${id}`;

/** Reads the sections of a chapter ahead, so turning a page doesn't wait. */
export const readAhead = (chapter: Chapter) =>
  chapter.sections.forEach(({ id }) => read(`/api/sections/${id}`).catch(() => {}));

export const useChapters = () => usePage<Chapter[]>("/api/chapters");
export const useFoods = () => usePage<Food[]>("/api/foods");
export const useSection = (id: string) => usePage<Section>(`/api/sections/${id}`);

function usePage<Page>(address: string) {
  const [page, setPage] = useState<Page | null>(null);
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
