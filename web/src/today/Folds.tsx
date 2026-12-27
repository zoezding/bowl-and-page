import { drawingOf } from "../badges/drawings";
import { type Day, inWords, weekdayAndDate } from "./days";
import styles from "./Folds.module.css";

interface Props {
  today: Day;
  /** The last three days with entries, the latest first. */
  past: Day[];
  /** The day the book is open at. */
  openAt: string;
  /** They just asked for them, so the keyboard goes on here. */
  autoFocus: boolean;
  onTurn: (day: Day) => void;
}

/** The last few days and today, closed, in a row under the book. On a phone they run down its end. */
export const Folds = ({ today, past, openAt, autoFocus, onTurn }: Props) => (
  <nav className={styles.folds} aria-label="Your diary, day by day">
    {[today, ...past].reverse().map((day, i) => (
      <button
        key={day.date}
        type="button"
        className={styles.fold}
        autoFocus={autoFocus && i === 0}
        aria-label={`${day === today ? "Today, " : ""}${weekdayAndDate(day.date)}`}
        aria-current={day.date === openAt ? "page" : undefined}
        onClick={() => day.date === openAt || onTurn(day)}
      >
        <span className={styles.stickers}>
          {day.entries
            .flatMap(({ badge }) => badge ?? [])
            .slice(-3)
            .map(({ id, coloured }) => (
              <img key={id} src={drawingOf(id, coloured ? "colour" : "outline")} alt="" />
            ))}
        </span>
        <span className={styles.face}>
          <b>{inWords(day.date, { day: "numeric" })}</b>
          {day === today ? "Today" : inWords(day.date, { weekday: "long" })}
        </span>
      </button>
    ))}
  </nav>
);
