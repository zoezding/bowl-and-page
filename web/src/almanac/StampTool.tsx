import { useEffect, useRef } from "react";
import { prefersStillness } from "../stillness";
import styles from "./Challenge.module.css";
import type { Chapter } from "./book";
import type { Press } from "./ink";
import { handStamp } from "./handStamp";

interface Props {
  chapter: Chapter;
  /** They pressed it before, so it comes down from above. */
  isAgain: boolean;
  onPress: (press: Press) => void;
}

/**
 * The wooden stamp. They hold it down and let go: a light press comes out patchy, and a long one fills.
 * From the keyboard, or with motion turned off, one press is a full stamp in the middle.
 */
export function StampTool({ chapter, isAgain, onPress }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const tool = useRef<ReturnType<typeof handStamp>>(null);
  const report = useRef(onPress);
  useEffect(() => {
    report.current = onPress;
  });

  useEffect(() => {
    const stamp = handStamp(canvas.current!, chapter.number, isAgain, (press) => report.current(press));
    tool.current = stamp;
    return stamp.stop;
  }, [chapter.number, isAgain]);

  return (
    <span className={styles.big}>
      <canvas ref={canvas} aria-hidden="true" />
      <button
        type="button"
        aria-label="Stamp this chapter"
        onPointerDown={(event) => {
          if (event.button !== 0) return;
          if (prefersStillness()) return tool.current!.pressOnce();
          // Then it is still held when the pointer leaves the page.
          event.currentTarget.setPointerCapture(event.pointerId);
          tool.current!.hold(event);
        }}
        onPointerMove={(event) => event.pointerType === "mouse" && tool.current!.follow(event)}
        onPointerUp={() => tool.current!.letGo()}
        // Someone scrolls instead.
        onPointerCancel={() => tool.current!.lift()}
        onPointerLeave={() => tool.current!.rest()}
        // Without a pointer, a click comes from the keyboard.
        onClick={(event) => event.detail === 0 && tool.current!.pressOnce()}
        onContextMenu={(event) => event.preventDefault()}
      />
    </span>
  );
}
