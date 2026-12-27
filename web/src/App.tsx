import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { lazy, Suspense } from "react";
import { BrowserRouter, Navigate, Route, Routes } from "react-router";
import { useSession } from "./api/session";
import { isInsideAnApp } from "./diary/chatApp";
import { Diary } from "./diary/Diary";
import { OpenInBrowser } from "./diary/OpenInBrowser";
import { EmptyPage } from "./frame/EmptyPage";
import { Home } from "./home/Home";
import { HealthData, PrivacyPolicy } from "./privacy/Privacy";

const Almanac = lazy(() =>
  import("./almanac/Almanac").then(({ Almanac }) => ({ default: Almanac })),
);

// The first badge has an address of its own, and only while we develop. It can't recognise
// signs of a hard time yet, so the built page, which goes online, doesn't have it at all.
const FirstBadge = import.meta.env.DEV
  ? lazy(() => import("./today/Today").then(({ Today }) => ({ default: Today })))
  : null;

/**
 * Someone with a diary goes on to Today. Everyone else sees Home, also when the server doesn't
 * answer, and with an invite their name is on the table.
 */
function Start() {
  const { data: session, isPending } = useSession();
  if (isPending) return null;
  const hasDiary = session?.who === "trial" || session?.who === "member";
  return hasDiary ? <Navigate to="/today" replace /> : <Home seat={session?.seat} />;
}

/** An invite link. Inside a chat app, a friend who hasn't written yet is asked for a real browser. */
function Invited() {
  const { data: session } = useSession();
  const isTooEarly = session?.who === "guest" && isInsideAnApp(navigator.userAgent);
  return isTooEarly ? <OpenInBrowser /> : <Start />;
}

const queries = new QueryClient();

export const App = () => (
  <QueryClientProvider client={queries}>
    <BrowserRouter>
      <Suspense>
        <Routes>
          <Route path="/almanac/*" element={<Almanac />} />
          <Route path="/sign-in" element={<EmptyPage title="Sign in" />} />
          <Route path="/today" element={<Diary />} />
          <Route path="/invite/:code" element={<Invited />} />
          <Route path="/settings" element={<EmptyPage title="Settings" />} />
          <Route path="/privacy" element={<PrivacyPolicy />} />
          <Route path="/health-data" element={<HealthData />} />
          {FirstBadge && <Route path="/first-badge" element={<FirstBadge />} />}
          <Route path="*" element={<Start />} />
        </Routes>
      </Suspense>
    </BrowserRouter>
  </QueryClientProvider>
);
