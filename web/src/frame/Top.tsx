import { Link, NavLink, useLocation } from "react-router";
import { useSession } from "../api/session";
import { GitHubLink } from "./GitHubLink";
import styles from "./Top.module.css";

/** Our name, the tabs and the way to our code, at the top of every page but Home. */
export function Top() {
  const { data: session } = useSession();
  const { pathname, state } = useLocation();
  const isMember = session?.who === "member";
  const canWrite = isMember || session?.who === "guest" || session?.who === "trial";
  return (
    <header className={styles.top}>
      <Link className={styles.name} to="/">
        Bowl &amp; Page
      </Link>
      <div className={styles.links}>
        <nav aria-label="Pages">
          {canWrite && (
            <NavLink className={styles.tab} to="/today">
              Today
            </NavLink>
          )}
          <NavLink className={styles.tab} to="/almanac">
            Almanac
          </NavLink>
          {isMember ? (
            <NavLink className={styles.tab} to="/settings">
              Settings
            </NavLink>
          ) : (
            session?.canSignIn && (
              <NavLink
                className={styles.tab}
                to="/sign-in"
                // Where "Not now, go back" leads.
                state={pathname === "/sign-in" ? state : { from: pathname }}
              >
                Sign in
              </NavLink>
            )
          )}
        </nav>
        <GitHubLink />
      </div>
    </header>
  );
}
