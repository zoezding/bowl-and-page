import type { CSSProperties } from "react";
import type { Schemas } from "../api/server";
import { pictureOf, widthOf } from "../pictures";
import styles from "./Foods.module.css";
import { standing } from "./standing";

interface Props {
  entries: Pick<Schemas["Entry"], "id" | "foods">[];
  /** The one they look at. Its foods are bigger. */
  lookedAt?: string;
  /** Only an example, so in grey. */
  isFaint?: boolean;
}

/** What they ate stands along the fold. The sentences below say the same, so nobody has it read out twice. */
export const Foods = ({ entries, lookedAt, isFaint = false }: Props) => (
  <div className={styles.foods} data-faint={isFaint} aria-hidden="true">
    {standing(entries, lookedAt)
      .flatMap(({ id, foods = [] }) => foods.map((food, i) => ({ id, food, isFirst: i === 0 })))
      .map(({ id, food, isFirst }, i) => {
        const { ratio, width } = sizeOf(food);
        return (
          <span
            key={`${id} ${food}`}
            className={styles.food}
            data-first={isFirst}
            data-big={id === lookedAt}
            style={{ "--width": width, "--i": i } as CSSProperties}
          >
            <img src={pictureOf(food)} style={{ aspectRatio: ratio }} alt="" />
          </span>
        );
      })}
  </div>
);

/** Compared to the height of the others. Wide ones are lower, or a fish would be huge. */
function sizeOf(food: string) {
  const ratio = widthOf(food);
  const isTall = food === "noodles" || food === "tortillas";
  const height = Math.min(1, (1.02 / ratio) ** 0.62) * (ratio < 0.75 ? 0.9 : 1) * (isTall ? 1.08 : 1);
  return { ratio, width: height * ratio };
}
