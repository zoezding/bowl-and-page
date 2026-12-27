import { Link, NavLink } from "react-router";
import styles from "./Top.module.css";

/** Our name and the tabs, at the top of every page but Home. */
export const Top = () => (
  <header className={styles.top}>
    <Link className={styles.name} to="/">
      Bowl &amp; Page
    </Link>
    <nav aria-label="Pages">
      <NavLink className={styles.tab} to="/almanac">
        Almanac
      </NavLink>
    </nav>
  </header>
);
