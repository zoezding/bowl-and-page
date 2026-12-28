import type { Schemas } from "../api/server";
import { useSession } from "../api/session";

export interface Tab {
  name: string;
  address: string;
  /** Where it is on the long sheet of paper, counted from the left. It never changes, whoever is here. */
  place: number;
}

const TODAY: Tab = { name: "Today", address: "/today", place: 0 };
const ALMANAC: Tab = { name: "Almanac", address: "/almanac", place: 1 };
const WEEK: Tab = { name: "Week", address: "/week", place: 2 };
const SETTINGS: Tab = { name: "Settings", address: "/settings", place: 3 };
const SIGN_IN: Tab = { name: "Sign in", address: "/sign-in", place: 3 };

function tabsOf(session?: Schemas["Session"]) {
  const isMember = session?.who === "member";
  // Whoever is new starts at the table on Home. A friend's place in the diary is there from the start.
  const hasDiary = isMember || session?.who === "trial" || session?.seat !== undefined;
  return [
    ...(hasDiary ? [TODAY] : []),
    ALMANAC,
    WEEK,
    ...(isMember ? [SETTINGS] : session?.canSignIn ? [SIGN_IN] : []),
  ];
}

/** The tabs this browser has, from left to right. */
export const useTabs = () => tabsOf(useSession().data);

/** The tab a page belongs to, such as "/almanac/iron". Home and the two privacy pages have none. */
export const tabAt = (path: string) =>
  [TODAY, ALMANAC, WEEK, SETTINGS, SIGN_IN].find(({ address }) => path === address || path.startsWith(`${address}/`));
