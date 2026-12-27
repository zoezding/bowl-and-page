import { Link, NavLink } from "react-router";
import { GitHubLink } from "./GitHubLink";
import styles from "./Top.module.css";

/** Our name, the tabs and the way to our code, at the top of every page but Home. */
export const Top = () => (
  <header className={styles.top}>
    <Link className={styles.name} to="/">
      Bowl &amp; Page
    </Link>
    <div className={styles.links}>
      <nav aria-label="Pages">
        <NavLink className={styles.tab} to="/almanac">
          Almanac
        </NavLink>
      </nav>
      <GitHubLink />
    </div>
  </header>
);
