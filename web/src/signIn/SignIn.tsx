import { useQuery } from "@tanstack/react-query";
import { Link, Navigate } from "react-router";
import { get } from "../api/server";
import { useSession } from "../api/session";
import { PlainPage } from "../frame/PlainPage";
import { type Day, dayAndMonth, inNumbers } from "../today/days";
import { useFromGoogle } from "./fromGoogle";
import styles from "./SignIn.module.css";

/** Signing in, in words only. The pictures of design/screens/sign-in/ come with task 0.14c. */
export function SignIn() {
  const { ending } = useFromGoogle();
  const { data: session, isPending } = useSession();
  const { data: days = [], isLoading } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Day[]>("/api/days"),
    enabled: session?.who === "trial",
  });
  if (isPending || isLoading) return null;
  if (session?.who === "member") return <Navigate to="/today" replace />;
  if (!session?.canSignIn) {
    return (
      <PlainPage name="Sign in">
        <p>
          {session
            ? "Sign-ups open later."
            : "Your diary isn’t opening right now. Nothing is lost. Reload the page in a moment."}
        </p>
      </PlainPage>
    );
  }

  const { who, keptUntil } = session;
  const hasSeat = who === "guest" || who === "trial";
  const isDown = ending === "down";
  const theirs = inNumbers(days);
  return (
    <PlainPage name="Sign in" title={theirs ? `Keep your ${theirs}` : "Open your diary"}>
      {ending === "cancelled" && (
        <p className={styles.ending} role="status">
          You’re not signed in yet.
        </p>
      )}
      {isDown && (
        <p className={styles.ending} role="status">
          Google isn’t answering, so you can’t sign in right now.{" "}
          {keptUntil && `What you wrote stays here until ${dayAndMonth(keptUntil)}. `}
          Try again in a few minutes.
        </p>
      )}
      {/* The server sends them on to Google, so this isn't a page of ours. */}
      <a className={styles.google} href="/auth/google">
        {isDown ? "Try Google again" : "Continue with Google"}
      </a>

      <div className={styles.notes}>
        <section>
          <h2>Who can see what you write</h2>
          <p>
            Our server, which stores it. Our AI provider, which sorts it. We don’t sell it, show ads next to it
            or train models on it.
          </p>
        </section>
        <section>
          <h2>What we ask Google for</h2>
          <p>
            Your email address and account ID, nothing else.{" "}
            {hasSeat ? "If you’re new, this makes your account." : "No account yet? Sign-ups open later."}
          </p>
        </section>
      </div>
      <p className={styles.links}>
        <Link to="/privacy">Privacy policy</Link> <Link to="/health-data">Your health data</Link>{" "}
        <Link to={hasSeat ? "/today" : "/"}>Not now, go back</Link>
      </p>
    </PlainPage>
  );
}
