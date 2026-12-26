import { useEffect, useRef, useState } from "react";
import styles from "./Almanac.module.css";
import type { Chapter } from "./book";
import { Movable } from "./Movable";
import { Mats, Thing } from "./Stage";

interface Props {
  bowl: NonNullable<Chapter["bowl"]>;
  onClose: () => void;
}

/** The picture of the first chapter: a bowl whose foods go onto the mats of their groups. */
export function Bowl({ bowl, onClose }: Props) {
  /** The foods that are on their mat already. */
  const [placed, setPlaced] = useState<string[]>([]);
  const [held, setHeld] = useState("");
  const [wrong, setWrong] = useState({ word: "", hint: "", mistakes: 0 });
  const stage = useRef<HTMLDivElement>(null);
  const again = useRef<HTMLButtonElement>(null);
  const waiting = bowl.foods.filter(({ word }) => !placed.includes(word));
  const isDone = waiting.length === 0;

  const hold = (word: string) => {
    setHeld(held === word ? "" : word);
    setWrong({ ...wrong, word: "", hint: "" });
  };
  const put = (word: string, mat: number) => {
    const food = bowl.foods.find((food) => food.word === word);
    if (!food) return;
    setHeld("");
    if (food.mat === mat) {
      setPlaced([...placed, word]);
      setWrong({ ...wrong, word: "", hint: "" });
    } else {
      setWrong({ word, hint: food.hint, mistakes: wrong.mistakes + 1 });
    }
  };

  // Whoever uses the keyboard goes from the food to the mats, and back to the next food.
  const wasHeld = useRef<string>(undefined);
  useEffect(() => {
    if (held === wasHeld.current) return;
    wasHeld.current = held;
    const next = held ? "[data-drop] button" : "[aria-pressed]";
    const target = stage.current?.querySelector<HTMLElement>(next) ?? again.current;
    target?.focus({ preventScroll: true });
  }, [held]);

  return (
    <>
      <div ref={stage} className={styles.bowl}>
        <div className={styles.inBowl}>
          {waiting.map(({ word, picture }) => (
            <Movable
              key={word}
              className={styles.waiting!}
              isPressed={held === word}
              mistakes={wrong.word === word ? wrong.mistakes : 0}
              onTap={() => hold(word)}
              onDrop={(mat) => put(word, Number(mat))}
            >
              <Thing word={word} picture={picture} />
            </Movable>
          ))}
        </div>
        <Mats
          mats={bowl.mats.map((name) => ({ name, holds: [], share: 1 }))}
          standing={bowl.foods.map((food) => ({
            thing: food,
            mat: food.mat,
            isStanding: placed.includes(food.word),
            delay: 0,
          }))}
          isHolding={held !== ""}
          onTapMat={(mat) => held && put(held, mat)}
        />
      </div>
      <div className={styles.said}>
        <p className={styles.task} role="status">
          {wrong.hint ||
            (isDone
              ? bowl.done
              : held
                ? "Now tap the mat it belongs on."
                : "Tap a food, then tap its mat.")}
        </p>
        <div className={styles.more}>
          {placed.length > 0 && (
            <button
              ref={again}
              type="button"
              className={styles.quiet}
              onClick={() => setPlaced([])}
            >
              Start again
            </button>
          )}
          <button type="button" className={styles.quiet} onClick={onClose}>
            Back to the chapter
          </button>
        </div>
      </div>
    </>
  );
}
