import { lazy, Suspense } from "react";
import { BrowserRouter, Route, Routes } from "react-router";
import { EmptyPage } from "./frame/EmptyPage";
import { Home } from "./home/Home";

const Almanac = lazy(() =>
  import("./almanac/Almanac").then(({ Almanac }) => ({ default: Almanac })),
);

// The first badge has an address of its own, and only while we develop. It can't recognise
// signs of a hard time yet, so the built page, which goes online, doesn't have it at all.
const FirstBadge = import.meta.env.DEV
  ? lazy(() => import("./today/Today").then(({ Today }) => ({ default: Today })))
  : null;

export const App = () => (
  <BrowserRouter>
    <Suspense>
      <Routes>
        <Route path="/almanac/:section?" element={<Almanac />} />
        <Route path="/sign-in" element={<EmptyPage title="Sign in" />} />
        <Route path="/today" element={<EmptyPage title="Today" />} />
        <Route path="/settings" element={<EmptyPage title="Settings" />} />
        <Route path="/privacy" element={<EmptyPage title="Privacy policy" />} />
        <Route path="/health-data" element={<EmptyPage title="Your health data" />} />
        {FirstBadge && <Route path="/first-badge" element={<FirstBadge />} />}
        <Route path="*" element={<Home />} />
      </Routes>
    </Suspense>
  </BrowserRouter>
);
