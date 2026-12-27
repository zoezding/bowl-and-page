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

type Place = readonly [number, number];

interface Props {
  shown: { count: number; word: string };
  /** Where the last one stands, when somebody tapped there. */
  added?: Place;
  /** Someone taps among them. */
  onAdd?: (place: Place) => void;
}

/** Ten thousand people as dots, and how many of them stand out. */
export function Crowd({ shown: { count, word }, added, onAdd }: Props) {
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

      const places: Place[] = PLACES.slice(0, count);
      if (added) places[count - 1] = added;
      for (const [x, y] of places) {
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
  }, [count, added]);

  const picture = (
    <canvas
      ref={canvas}
      role="img"
      aria-label={`${PEOPLE.toLocaleString("en")} dots, ${count} of them large`}
    />
  );
  return (
    <div className={styles.crowd}>
      {onAdd ? (
        <button
          type="button"
          aria-label="Add a person"
          onClick={({ clientX, clientY, detail, currentTarget }) => {
            const box = currentTarget.getBoundingClientRect();
            // The keyboard has no place of its own.
            const place: Place = detail
              ? [(clientX - box.left) / box.width, (clientY - box.top) / box.height]
              : PLACES[count]!;
            onAdd(place);
          }}
        >
          {picture}
        </button>
      ) : (
        picture
      )}
      <span className={styles.card}>{word}</span>
    </div>
  );
}
