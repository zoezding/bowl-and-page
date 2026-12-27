import type { CSSProperties } from "react";
import { pictureOf } from "../pictures";
import styles from "./Almanac.module.css";
import type { FigureProps } from "./Figure";
import figure from "./Figure.module.css";
import { Thing } from "./Stage";

/** A magnifying glass that goes to the food they tap, and shows what is in it. */
export function Glass({ drawn, now, onAsk }: FigureProps) {
  const place = drawn.foods.findIndex(({ word }) => word === now?.name);
  const food = drawn.foods[place];
  return (
    <div className={figure.table} style={{ "--foods": drawn.foods.length } as CSSProperties}>
      <div
        className={figure.glass}
        data-over={food !== undefined}
        style={{ "--place": Math.max(0, place) } as CSSProperties}
        aria-hidden="true"
      >
        <svg viewBox="0 0 100 150">
          <path d="M50 101V142" />
          <circle cx="50" cy="50" r="46.5" />
        </svg>
        {food && now && (
          <div key={food.word} className={figure.seen}>
            <img src={pictureOf(food.picture)} alt="" />
            {now.brings?.map((name) => (
              <span key={name}>{name}</span>
            ))}
          </div>
        )}
      </div>
      <div className={`${figure.foods} ${figure.under}`} role="group" aria-label={drawn.title}>
        {drawn.foods.map((one) => (
          <button
            key={one.word}
            type="button"
            className={styles.waiting}
            aria-pressed={one === food}
            onClick={() => onAsk(one.word)}
          >
            <Thing {...one} />
          </button>
        ))}
      </div>
      {/* The glass is only a picture. This is what it shows */}
      <p className={figure.spoken} role="status">
        {now?.brings && `${now.name} brings ${now.brings.join(", ")}.`}
      </p>
    </div>
  );
}
