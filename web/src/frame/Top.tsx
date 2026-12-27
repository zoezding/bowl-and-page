import { Link, NavLink } from "react-router";
import { useSession } from "../api/session";
import { GitHubLink } from "./GitHubLink";
import styles from "./Top.module.css";

/** Our name, the tabs and the way to our code, at the top of every page but Home. */
export function Top() {
  const { data: session } = useSession();
  const canWrite = session?.who === "guest" || session?.who === "trial";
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
        </nav>
        <GitHubLink />
      </div>
    </header>
  );
}
