import { useEffect, useRef, useState } from "react";
import { Stage, type SceneFile, type Telling } from "../acts/stage";
import styles from "./Almanac.module.css";
import { useAnimation } from "./book";

// One small file for each section, only fetched when its badge acts.
const scenes = import.meta.glob<SceneFile>("../acts/scenes/*.js");

interface Props {
  id: string;
  name: string;
  /** How large the coloured badge was, in pixels. The stage opens up from its circle. */
  round: number;
  onClose: () => void;
}

/** The badge acts out its lesson. It plays once by itself, and then waits for a hand. */
export function ActingBadge({ id, name, round, onClose }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const stage = useRef<Stage>(null);
  const { page: words } = useAnimation(id);
  const [{ words: said = "", button = "Stop" }, setTold] = useState<Telling>({});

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

  return (
    <div className={styles.act}>
      <canvas ref={canvas} role="img" aria-label={`Moving picture for ${name}`} />
      <div className={styles.saying}>
        <div className={styles.controls}>
          <button type="button" className={styles.outlined} onClick={() => stage.current?.press()}>
            {button}
          </button>
          <button type="button" aria-label="Close" onClick={onClose}>
            ×
          </button>
        </div>
        <p role="status">{said}</p>
      </div>
    </div>
  );
}
