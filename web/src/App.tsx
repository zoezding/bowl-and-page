import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { lazy, Suspense, useEffect } from "react";
import { BrowserRouter, Navigate, Route, Routes, useLocation } from "react-router";
import { readContentsAhead } from "./almanac/book";
import { isOnlyTheBook } from "./api/onlyTheBook";
import { useSession } from "./api/session";
import { LongSheet } from "./frame/LongSheet";
import { PageLight } from "./frame/PageLight";
import { tabAt } from "./frame/tabs";
import { Home } from "./home/Home";
import { Paper } from "./paper/Paper";
import { HealthData, PrivacyPolicy } from "./privacy/Privacy";
import { Settings } from "./settings/Settings";
import { StopEmail } from "./settings/StopEmail";
import { Telegram } from "./settings/Telegram";
import { SignIn } from "./signIn/SignIn";
import { isInsideAnApp } from "./today/chatApp";
import { Today } from "./today/Today";
import { Week } from "./week/Week";

const fetchAlmanac = () => import("./almanac/Almanac").then(({ Almanac }) => ({ default: Almanac }));
const Almanac = lazy(fetchAlmanac);
const Book = lazy(() => import("./paper/Book").then(({ Book }) => ({ default: Book })));

/** Fetches the Food Almanac once another tab is open and quiet, so the paper turns to it at once. */
function AlmanacAhead() {
  const hasTabs = tabAt(useLocation().pathname) !== undefined;
  useEffect(() => {
    if (!hasTabs) return;
    const timer = setTimeout(() => {
      fetchAlmanac().catch(() => {});
      readContentsAhead();
    }, 1500);
    return () => clearTimeout(timer);
  }, [hasTabs]);
  return null;
}

/**
 * Someone with a diary goes on to Today. Everyone else sees Home, also when the server doesn't
 * answer, and with an invite their name is on the table. Inside a chat app, a guest is asked for a real browser
 * first. The link they copy there has to lead to a table where they can write, and until the site is open, only an
 * invite does.
 */
function Start({ isInvite = false }) {
  const { data: session, isFetched } = useSession();
  if (!isFetched) return null;
  if (session?.who === "trial" || session?.who === "member") return <Navigate to="/today" replace />;
  const canMove = session?.who === "guest" && (isInvite || session.isOpen);
  return <Home session={session} isInChat={canMove && isInsideAnApp(navigator.userAgent)} />;
}

const AllPages = () => (
  <Routes>
    <Route path="/almanac/*" element={<Almanac />} />
    <Route path="/sign-in" element={<SignIn />} />
    <Route path="/today/:date?" element={<Today />} />
    <Route path="/week/:date?" element={<Week />} />
    <Route path="/paper/week/:date" element={<Paper kind="week" />} />
    <Route path="/paper/day/:date" element={<Paper kind="day" />} />
    <Route path="/paper/everything" element={<Paper kind="everything" />} />
    <Route path="/paper/almanac" element={<Book />} />
    <Route path="/invite/:code" element={<Start isInvite />} />
    <Route path="/settings" element={<Settings />} />
    <Route path="/settings/telegram" element={<Telegram />} />
    <Route path="/emails/stop/:key" element={<StopEmail />} />
    <Route path="/privacy" element={<PrivacyPolicy />} />
    <Route path="/health-data" element={<HealthData />} />
    <Route path="*" element={<Start />} />
  </Routes>
);

/** Without a server, nobody has a diary. An old link to one leads to the table. */
const PagesOfTheBook = () => (
  <Routes>
    <Route path="/" element={<Home session={{ who: "stranger" }} />} />
    <Route path="/almanac/*" element={<Almanac />} />
    <Route path="/week" element={<Week />} />
    <Route path="/paper/almanac" element={<Book />} />
    <Route path="/privacy" element={<PrivacyPolicy />} />
    <Route path="*" element={<Navigate to="/" replace />} />
  </Routes>
);

const queries = new QueryClient();

export const App = () => (
  <QueryClientProvider client={queries}>
    <PageLight />
    <BrowserRouter>
      <AlmanacAhead />
      <LongSheet>
        <Suspense>
          {isOnlyTheBook ? <PagesOfTheBook /> : <AllPages />}
        </Suspense>
      </LongSheet>
    </BrowserRouter>
  </QueryClientProvider>
);
