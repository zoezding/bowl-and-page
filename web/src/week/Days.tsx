import type { CSSProperties } from "react";
import { Link } from "react-router";
import type { Schemas } from "../api/server";
import { drawingOf } from "../badges/drawings";
import { pictureOf } from "../pictures";
import { inWords, weekdayAndDate } from "../today/days";
import { type Day, isAbout, standing, type Week } from "./looking";
import { placesOf } from "./places";
import styles from "./Week.module.css";

interface Props {
  week: Week;
  /** What they look at. The other foods lie down, and the other words fade. */
  about?: string;
  /** When there is nothing to look for, no food can be tapped. */
  onPick?: (about: string) => void;
}

/** Seven folds of paper, and on a phone seven rows. While badges are stopped, only the days with words. */
export function Days({ week: { days, stopped }, about, onPick }: Props) {
  const written = days.filter(({ entries }) => entries.length > 0);
  return (
    <div
      className={styles.week}
      role="group"
      aria-label="The week"
      data-flat={stopped}
      data-few={written.length > 0 && written.length < 3}
      data-blank={written.length === 0}
    >
      {(stopped ? written : days).map((day, i) => (
        <Fold key={day.date} {...{ day, i, about, onPick }} isFlat={stopped} />
      ))}
    </div>
  );
}

function Fold({ day, i, about, onPick, isFlat }: {
  day: Day; i: number; about?: string; onPick?: Props["onPick"]; isFlat?: boolean;
}) {
  const { date, entries, badges } = day;
  const isEmpty = entries.length === 0;
  const slipsOf = (entry: (typeof entries)[number]) =>
    entry.feelings.map(({ words }) => ({ words, isFaded: !isAbout(entry, about) }));
  const slips = entries.flatMap(slipsOf);
  return (
    <section
      className={styles.day}
      aria-label={`${weekdayAndDate(date)}${isEmpty ? ", nothing written" : ""}`}
      data-empty={isEmpty}
      // Two slips, or three entries, need more room.
      style={{ "--day": i, "--wide": slips.length > 1 ? 1.36 : entries.length > 2 ? 1.24 : 1 } as CSSProperties}
    >
      <span className={styles.paper} aria-hidden="true" />
      {!isEmpty && !isFlat && <Foods {...{ day, about, onPick }} />}
      <div className={styles.text}>
        <h2>
          {inWords(date, { weekday: "short" })} <span>{inWords(date, { day: "numeric" })}</span>
        </h2>
        {badges.length > 0 && <Badges badges={badges.slice(-3)} />}
        {/* A wide page has them on the wall. Two have room there, and the words of the others are below. */}
        {slips.length > 0 && <Slips slips={slips.slice(0, 2)} isOnTheWall />}
        {entries.map((entry, place) => (
          <div key={place} className={styles.entry} data-faded={!isAbout(entry, about)}>
            <p>{entry.words}</p>
            {entry.feelings.length > 0 && <Slips slips={slipsOf(entry)} />}
          </div>
        ))}
      </div>
    </section>
  );
}

/** How they felt, on slips of paper. Only one of the two places shows them. */
const Slips = ({ slips, isOnTheWall }: { slips: { words: string; isFaded: boolean }[]; isOnTheWall?: boolean }) => (
  <div className={isOnTheWall ? styles.wall : styles.below}>
    {slips.map(({ words, isFaded }, i) => (
      <span key={i} className={styles.slip} data-faded={isFaded}>
        <span>{words}</span>
      </span>
    ))}
  </div>
);

function Foods({ day, about, onPick }: { day: Day; about?: string; onPick?: Props["onPick"] }) {
  const usual = placesOf(standing(day));
  const now = placesOf(standing(day, about));
  const weekday = inWords(day.date, { weekday: "long" });
  return (
    <div className={styles.foods}>
      {day.entries.flatMap(({ meals }, entry) =>
        meals.flatMap(({ foods }, meal) =>
          foods.map(({ badge, name }, i) => {
            const key = `${entry}-${meal}-${i}`;
            const place = now.get(key) ?? usual.get(key);
            if (!badge || !place) return null;
            // A food that isn't meant lies down where it stood.
            const isDown = !now.has(key);
            const drawing = (
              <span className={styles.stands}>
                <img className={styles.shadow} src={pictureOf(badge)} alt="" />
                <img src={pictureOf(badge)} alt="" />
              </span>
            );
            const looks = { className: styles.food, "data-down": isDown, style: place as CSSProperties };
            return onPick ? (
              <button
                key={key}
                type="button"
                aria-label={`${name}, ${weekday}`}
                aria-hidden={isDown}
                tabIndex={isDown ? -1 : undefined}
                onClick={() => onPick(badge)}
                {...looks}
              >
                {drawing}
              </button>
            ) : (
              <span key={key} aria-hidden="true" {...looks}>
                {drawing}
              </span>
            );
          }),
        ),
      )}
    </div>
  );
}

/** Those they coloured in. Each leads to its page in the book. */
export const Badges = ({ badges }: { badges: Schemas["WeekBadge"][] }) => (
  <ul className={styles.badges}>
    {badges.map(({ id, name }) => (
      <li key={id}>
        <Link to={`/almanac/${id}`} title={name}>
          <img src={drawingOf(id, "colour")} alt={name} />
        </Link>
      </li>
    ))}
  </ul>
);
