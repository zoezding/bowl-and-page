import { useEffect, useRef, type Ref } from "react";
import styles from "./Challenge.module.css";
import type { Chapter } from "./book";
import { drawingOfStamp, fitCanvas, inked, sizeOfStamp, type Press } from "./ink";

interface Props {
  chapter: Chapter;
  press: Press;
  /** On the opening of the chapter it fills its small square, and lies in the middle of it. */
  isSmall?: boolean;
  ref?: Ref<HTMLSpanElement>;
}

/** The big stamp of a chapter, the way someone pressed it. */
export function Print({ chapter, press, isSmall = false, ref }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const { force, angle, across, down } = press;

  useEffect(() => {
    const page = canvas.current!;
    let print: HTMLCanvasElement | undefined;
    const paint = () => {
      const { width, height } = fitCanvas(page);
      if (!print) return;
      const size = isSmall ? Math.min(width, height) * 0.94 : sizeOfStamp(width, height);
      const paper = page.getContext("2d")!;
      paper.translate(width * (isSmall ? 0.5 : across), height * (isSmall ? 0.5 : down));
      paper.rotate(angle);
      paper.drawImage(print, -size / 2, -size / 2, size, size);
    };
    const sizes = new ResizeObserver(paint);
    sizes.observe(page);
    let wanted = true;
    drawingOfStamp(chapter.number).then(
      (drawing) => {
        if (!wanted) return;
        print = inked(drawing, { force, angle, across, down });
        paint();
      },
      () => {}, // Then the words beside it still say when it was stamped.
    );
    return () => {
      wanted = false;
      sizes.disconnect();
    };
  }, [chapter.number, force, angle, across, down, isSmall]);

  return (
    <span
      ref={ref}
      className={isSmall ? styles.small : styles.big}
      role="img"
      tabIndex={-1}
      aria-label={`The big stamp for ${chapter.name}`}
    >
      <canvas ref={canvas} />
    </span>
  );
}
