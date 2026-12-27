import { drawingOf } from "../badges/drawings";
import { badgesOf, type Day } from "./days";
import folds from "./Folds.module.css";
import styles from "./Today.module.css";

interface Props {
  day: Day;
  onOpen: (entry: string) => void;
  onBack: () => void;
}

/** The right page of an earlier day: the badges it brought. A tap brings back the question of one. */
export function DayBadges({ day, onOpen, onBack }: Props) {
  const badges = day.entries.flatMap((entry) => badgesOf(entry).map((badge) => ({ entry: entry.id, ...badge })));
  return (
    <section className={badges.length > 0 ? styles.right : `${styles.right} ${styles.flat}`} aria-label="Badges">
      {badges.length > 0 && (
        <>
          <div className={styles.wall} />
          <div className={folds.row} data-many={badges.length > 4}>
            {badges.map(({ entry, id, name, coloured }) => (
              <button key={`${entry} ${id}`} type="button" className={folds.badge} onClick={() => onOpen(entry)}>
                <img src={drawingOf(id, coloured ? "colour" : "outline")} alt="" />
                <span>{name}</span>
              </button>
            ))}
          </div>
        </>
      )}
      <div className={badges.length > 0 ? folds.below : undefined}>
        <BackToToday onBack={onBack} />
      </div>
    </section>
  );
}

export const BackToToday = ({ onBack }: { onBack: () => void }) => (
  <button type="button" className={styles.write} onClick={onBack}>
    Back to today
  </button>
);
