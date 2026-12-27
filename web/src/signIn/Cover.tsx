import { useLayoutEffect, useRef } from "react";
import { Pile } from "../almanac/pile";
import { pictureOf } from "../pictures";
import styles from "./SignIn.module.css";

/** The first ones lie at the bottom. A phone has room for seven. */
const FOODS = [
  "leafy-greens", "noodles", "bread", "rice", "tomatoes", "berries", "coffee", "eggs", "nuts", "peppers",
];

/** The cover of the diary, with foods to pick up and throw. */
export function Cover() {
  const pit = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    const foods = ([...pit.current!.children] as HTMLElement[]).filter((food) => food.offsetParent);
    const pile = new Pile(pit.current!, foods, 14, () => {}, () => {});
    return () => pile.stop();
  }, []);

  return (
    <section className={styles.cover} aria-label="Cover">
      <p className={styles.name}>Bowl &amp; Page</p>
      <p>Every bowl has a page</p>
      <div ref={pit} className={styles.pit} aria-hidden="true">
        {FOODS.map((food) => (
          <span key={food}>
            <img src={pictureOf(food)} alt="" draggable={false} />
          </span>
        ))}
      </div>
    </section>
  );
}
