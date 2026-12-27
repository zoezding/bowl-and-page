import { useEffect, useRef, useState } from "react";
import { Stage, type SceneFile, type Telling } from "../acts/stage";
import styles from "./Almanac.module.css";
import type { Animation } from "./book";

// One small file for each section, only fetched when its badge acts.
const scenes = import.meta.glob<SceneFile>("../acts/scenes/*.js");

interface Props {
  id: string;
  name: string;
  /** What it says, once that has arrived. */
  words: Animation | null;
  /** How large the coloured badge was, in pixels. The stage opens up from its circle. */
  round: number;
  onClose: () => void;
}

/**
 * The badge acts out its lesson, on a card with its words under it. It plays once by itself,
 * and then waits for a hand.
 */
export function ActingBadge({ id, name, words, round, onClose }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const card = useRef<HTMLDivElement>(null);
  const stage = useRef<Stage>(null);
  const [{ words: said = "", button = null }, setTold] = useState<Telling>({});

  useEffect(() => {
    if (!words) return;
    let isWanted = true;
    void scenes[`../acts/scenes/${id}.js`]!().then((file) => {
      if (!isWanted) return;
      stage.current = new Stage({
        canvas: canvas.current!,
        badge: id,
        file,
        ...words,
        round,
        tell: (telling) => setTold((before) => ({ ...before, ...telling })),
      });
      stage.current.play();
    });
    return () => {
      isWanted = false;
      stage.current?.close();
      stage.current = null;
    };
  }, [id, words, round]);

  // The card is as high as its longest words from the start, so nothing under it moves.
  const longest = words?.spoken.reduce((a, b) => (b.length > a.length ? b : a), "");

  return (
    <div className={styles.act}>
      <div ref={card} className={styles.photo} tabIndex={-1}>
        <div className={styles.picture}>
          <canvas ref={canvas} role="img" aria-label={`Moving picture for ${name}`} />
        </div>
        <div className={styles.saying}>
          <p className={styles.longest} aria-hidden="true">
            {longest} <span className={styles.again}>Start over</span>
          </p>
          <p>
            <span role="status">{said}</span>{" "}
            {button && (
              <button
                type="button"
                className={styles.again}
                onClick={() => {
                  stage.current?.press();
                  // The button goes away, and the keyboard stays with the picture.
                  card.current?.focus({ preventScroll: true });
                }}
              >
                {button}
              </button>
            )}
          </p>
        </div>
        <button type="button" className={styles.shut} aria-label="Close" onClick={onClose}>
          ×
        </button>
      </div>
    </div>
  );
}
