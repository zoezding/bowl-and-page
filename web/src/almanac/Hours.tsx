import type { CSSProperties } from "react";
import styles from "./Almanac.module.css";
import type { FigureProps } from "./Figure";
import figure from "./Figure.module.css";
import { Thing } from "./Stage";

/** The foods of a meal on their way through the body. Moving the time moves them. */
export function Hours({ drawn, now, onAsk }: FigureProps) {
  const moment = Math.max(0, drawn.asks.findIndex((ask) => ask === now));
  return (
    <>
      <div className={figure.way}>
        {drawn.places?.map((place) => (
          <div key={place} className={styles.mat}>
            <p className={styles.matName}>{place}</p>
          </div>
        ))}
        {drawn.foods.map((food, index) => (
          <div
            key={food.word}
            className={`${styles.waiting} ${figure.travelling}`}
            data-taken={now?.taken?.includes(food.word)}
            style={{ "--at": now?.at?.[index] ?? 0, "--turn": index } as CSSProperties}
          >
            <Thing {...food} />
          </div>
        ))}
      </div>
      <div className={figure.time}>
        <input
          type="range"
          min={0}
          max={drawn.asks.length - 1}
          value={moment}
          aria-label="Time since the first bite"
          aria-valuetext={now?.name}
          onChange={(event) => onAsk(drawn.asks[Number(event.target.value)]!.name)}
        />
        {/* The slider says these itself, so a screen reader doesn't need them twice */}
        <div className={figure.moments} aria-hidden="true">
          {drawn.asks.map(({ name }) => (
            <span key={name} data-now={name === now?.name} onClick={() => onAsk(name)}>
              {name}
            </span>
          ))}
        </div>
      </div>
    </>
  );
}
