import { lazy, Suspense } from "react";
import { Home } from "./home/Home";

// The first badge has an address of its own, and only while we develop. It can't recognise
// signs of a hard time yet, so the built page, which goes online, doesn't have it at all.
const FirstBadge = import.meta.env.DEV
  ? lazy(() => import("./today/Today").then(({ Today }) => ({ default: Today })))
  : null;

// Routes arrive in task 0.5. Until then we look at the address ourselves.
export function App() {
  if (FirstBadge && location.pathname === "/first-badge") {
    return (
      <Suspense>
        <FirstBadge />
      </Suspense>
    );
  }
  return <Home />;
}
