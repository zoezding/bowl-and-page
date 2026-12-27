import { Link, NavLink, useLocation } from "react-router";
import { GitHubLink } from "./GitHubLink";
import { stepBack, useSteppedBack } from "./LongSheet";
import { useTabs } from "./tabs";
import styles from "./Top.module.css";

/** Our name, the tabs and the way to our code, at the top of every page but Home. */
export function Top() {
  const { pathname, state } = useLocation();
  const tabs = useTabs();
  const isFar = useSteppedBack();
  const hasDiary = tabs.some(({ name }) => name === "Today");
  return (
    <header className={styles.top}>
      <Link className={styles.name} to="/">
        Bowl &amp; Page
      </Link>
      {hasDiary && (
        <button type="button" className={styles.stepBack} aria-pressed={isFar} onClick={() => stepBack(!isFar)}>
          {isFar ? "Back to the page" : "Step back"}
        </button>
      )}
      <div className={styles.links}>
        <nav aria-label="Pages">
          {tabs.map(({ name, address }) => (
            <NavLink
              key={name}
              className={styles.tab}
              to={address}
              // On the way to signing in: where "Not now, go back" leads.
              state={name === "Sign in" ? (pathname === address ? state : { from: pathname }) : undefined}
            >
              {name}
            </NavLink>
          ))}
        </nav>
        <GitHubLink />
      </div>
    </header>
  );
}
