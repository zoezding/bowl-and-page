import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { lazy, Suspense } from "react";
import { BrowserRouter, Navigate, Route, Routes } from "react-router";
import { useSession } from "./api/session";
import { PageLight } from "./frame/PageLight";
import { Home } from "./home/Home";
import { HealthData, PrivacyPolicy } from "./privacy/Privacy";
import { Settings } from "./settings/Settings";
import { SignIn } from "./signIn/SignIn";
import { isInsideAnApp } from "./today/chatApp";
import { Today } from "./today/Today";

const Almanac = lazy(() =>
  import("./almanac/Almanac").then(({ Almanac }) => ({ default: Almanac })),
);

/**
 * Someone with a diary goes on to Today. Everyone else sees Home, also when the server doesn't
 * answer, and with an invite their name is on the table.
 */
function Start() {
  const { data: session, isFetched } = useSession();
  if (!isFetched) return null;
  const hasDiary = session?.who === "trial" || session?.who === "member";
  return hasDiary ? <Navigate to="/today" replace /> : <Home session={session} />;
}

/** An invite link. Inside a chat app, a friend who hasn't written yet is asked for a real browser. */
function Invited() {
  const { data: session } = useSession();
  const isTooEarly = session?.who === "guest" && isInsideAnApp(navigator.userAgent);
  return isTooEarly ? <Home session={session} isInChat /> : <Start />;
}

const queries = new QueryClient();

export const App = () => (
  <QueryClientProvider client={queries}>
    <PageLight />
    <BrowserRouter>
      <Suspense>
        <Routes>
          <Route path="/almanac/*" element={<Almanac />} />
          <Route path="/sign-in" element={<SignIn />} />
          <Route path="/today/:date?" element={<Today />} />
          <Route path="/invite/:code" element={<Invited />} />
          <Route path="/settings" element={<Settings />} />
          <Route path="/privacy" element={<PrivacyPolicy />} />
          <Route path="/health-data" element={<HealthData />} />
          <Route path="*" element={<Start />} />
        </Routes>
      </Suspense>
    </BrowserRouter>
  </QueryClientProvider>
);
