import styles from "./Almanac.module.css";
import type { FigureProps } from "./Figure";
import figure from "./Figure.module.css";
import { Thing } from "./Stage";

/** The foods of the bowl in pencil. A nutrient gives colour to those that bring it. */
export const Nutrients = ({ drawn, now, onAsk }: FigureProps) => (
  <>
    <ul className={figure.foods}>
      {drawn.foods.map((food) => (
        <li
          key={food.word}
          className={styles.waiting}
          data-brings={
            now?.strong?.includes(food.word) ? "a lot" : now?.light?.includes(food.word) ? "some" : "none"
          }
        >
          <Thing {...food} />
        </li>
      ))}
    </ul>
    <div className={figure.asks} role="group" aria-label={drawn.title}>
      {drawn.asks.map(({ name }) => (
        <button key={name} type="button" aria-pressed={now?.name === name} onClick={() => onAsk(name)}>
          {name}
        </button>
      ))}
    </div>
  </>
);
