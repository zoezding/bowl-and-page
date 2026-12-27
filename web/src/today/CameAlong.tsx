import { Link } from "react-router";
import type { Schemas } from "../api/server";
import { BadgeRow } from "./BadgePicture";
import { BackToToday } from "./DayBadges";
import { count } from "./days";
import styles from "./Today.module.css";

interface Props {
  badges: Schemas["EntryBadge"][];
  /** Only when the book is open at an earlier day. */
  onBack?: () => void;
}

/** The right page when they have just signed in for the first time: the badges of the trial are still theirs. */
export const CameAlong = ({ badges, onBack }: Props) => (
  <section className={styles.right} aria-label="Badges">
    <div className={styles.wall}>
      <BadgeRow badges={badges} />
    </div>
    <div className={styles.words}>
      <h2>{count(badges.length, "badge", "badges")} came with you</h2>
      {/* The cover only has the ones in colour. */}
      {badges.some(({ coloured }) => coloured) && (
        <p className={styles.ways}>
          <Link to="/almanac">See {badges.length === 1 ? "it" : "them"} on the cover</Link>
        </p>
      )}
      {onBack && (
        <p className={styles.back}>
          <BackToToday onBack={onBack} />
        </p>
      )}
    </div>
  </section>
);
