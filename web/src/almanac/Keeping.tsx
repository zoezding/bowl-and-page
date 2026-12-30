import { Link, useLocation } from "react-router";
import { isOnlyTheBook } from "../api/onlyTheBook";
import { useSession } from "../api/session";
import { dayAndMonth } from "../today/days";
import styles from "./Almanac.module.css";
import { dateOf, useBadges, useStickers } from "./stickers";

// How long the stickers stay. These are the only two places in the book that mention signing in, and what
// they say is in `product/food-almanac.md`.

const longDate = new Intl.DateTimeFormat("en-US", { month: "long", day: "numeric" });

function useKeeping() {
  const { data: session } = useSession();
  const { data: badges } = useBadges();
  const isMember = session?.who === "member";
  // Until the site is open, nobody can make an account without an invite.
  const hasSeat = isMember || session?.who === "guest" || session?.who === "trial";
  const isOpen = hasSeat && session.canSignIn === true;
  return {
    isMember,
    /** The server has this one. */
    has: (id: string) => badges?.coloured.some((badge) => badge.id === id) ?? false,
    until: badges?.keptUntil && dayAndMonth(badges.keptUntil),
    // In a hard time nobody is asked to come back and sign in.
    canSignIn: isOpen && !badges?.stopped,
    isLater: !isOnlyTheBook && !isOpen && !badges?.stopped,
  };
}

/** One line under the cover. */
export function UnderTheCover() {
  const { isMember, until, canSignIn, isLater } = useKeeping();
  const isOne = Object.keys(useStickers()).length === 1;
  if (isMember) return null;
  return (
    <p className={styles.keep}>
      {until ? `${isOne ? "This one stays" : "These stay"} until ${until}.` : "Your stickers stay in this browser."}{" "}
      {until && canSignIn && (
        <>
          <SignIn /> to keep {isOne ? "it, and your diary with it" : "them, and your diary with them"}.
        </>
      )}
      {isLater && "Sign-ups open later."}
    </p>
  );
}

/** After a right answer that earned a sticker. */
export function OneMore({ id, day }: { id: string; day: string }) {
  const { isMember, has, until, canSignIn, isLater } = useKeeping();
  return (
    <p>
      <strong>One more for the cover.</strong>{" "}
      {isMember ? (
        `It’s dated ${longDate.format(dateOf(day))}.`
      ) : (
        <>
          {has(id) ? `It stays until ${until}.` : "It stays in this browser."}{" "}
          {has(id) && canSignIn && "Sign in to keep it."}
          {isLater && (
            <>
              <span className={styles.together}>Sign-ups</span> open later.
            </>
          )}
        </>
      )}
    </p>
  );
}

/** Beside the button to the next page, when signing in keeps this one. */
export function WayToKeep({ id }: { id: string }) {
  const { isMember, has, canSignIn } = useKeeping();
  return !isMember && has(id) && canSignIn && <SignIn />;
}

/** Afterwards they come back to this page. */
const SignIn = () => (
  <Link className={styles.signIn} to="/sign-in" state={{ from: useLocation().pathname }}>
    Sign in
  </Link>
);
