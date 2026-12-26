import { useEffect, useRef } from "react";
import styles from "./Almanac.module.css";

const PEOPLE = 10_000;
/** Where the ones that stand out are, as parts of the width and the height. */
const PLACES = [
  [0.24, 0.3],
  [0.73, 0.7],
  [0.56, 0.2],
  [0.4, 0.78],
] as const;

/** Ten thousand people as dots, and how many of them stand out. */
export function Crowd({ count, words }: { count: number; words: string }) {
  const canvas = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const field = canvas.current!;
    const draw = () => {
      const { clientWidth: width, clientHeight: height } = field;
      if (!width || !height) return;
      const sharpness = Math.min(2, devicePixelRatio);
      field.width = width * sharpness;
      field.height = height * sharpness;
      const pen = field.getContext("2d")!;
      pen.scale(sharpness, sharpness);

      const columns = Math.ceil(Math.sqrt((PEOPLE * width) / height));
      const rows = Math.ceil(PEOPLE / columns);
      const across = width / columns;
      const down = height / rows;
      // The same crowd every time.
      let seed = 7;
      const chance = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
      const size = Math.min(across, down) * 0.27;
      pen.fillStyle = "#9d988c";
      pen.beginPath();
      for (let person = 0; person < PEOPLE; person++) {
        const x = ((person % columns) + 0.3 + chance() * 0.4) * across;
        const y = (Math.floor(person / columns) + 0.3 + chance() * 0.4) * down;
        pen.moveTo(x + size, y);
        pen.arc(x, y, size, 0, 7);
      }
      pen.fill();

      for (const [x, y] of PLACES.slice(0, count)) {
        pen.beginPath();
        pen.arc(x * width, y * height, 11, 0, 7);
        pen.fillStyle = "#faf9f6";
        pen.fill();
        pen.beginPath();
        pen.arc(x * width, y * height, 7.5, 0, 7);
        pen.fillStyle = "#6e2b34";
        pen.fill();
      }
    };
    const sizes = new ResizeObserver(draw);
    sizes.observe(field);
    return () => sizes.disconnect();
  }, [count]);

  return (
    <div className={styles.crowd}>
      <canvas ref={canvas} role="img" aria-label={`${PEOPLE.toLocaleString("en")} dots, ${count} of them large`} />
      {words && <span className={styles.card}>{words}</span>}
    </div>
  );
}
