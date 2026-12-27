import { type CSSProperties, useState } from "react";
import { isTime, SUN, type Time } from "./looking";
import styles from "./Week.module.css";

const FIRST = 6;
const LAST = 22;
const wayTo = (hour: number) => (hour - FIRST) / (LAST - FIRST);
const capital = (words: string) => words.charAt(0).toUpperCase() + words.slice(1);

interface Props {
  hour: number;
  about?: string;
  onMove: (hour: number) => void;
  onPick: (time: Time) => void;
}

/** The sun goes from morning to evening. Dragging it shows what they ate at that time of the day. */
export function Sun({ hour, about, onMove, onPick }: Props) {
  const [isHeld, setHeld] = useState(false);
  const time = about && isTime(about) ? about : undefined;
  return (
    <div
      className={styles.sky}
      role="group"
      aria-label="Time of day"
      data-held={isHeld}
      style={{ "--way": wayTo(hour) } as CSSProperties}
    >
      <svg className={styles.arc} viewBox="0 0 1 1" preserveAspectRatio="none" aria-hidden="true">
        <path d="M0 1 Q.5 -1 1 1" />
      </svg>
      <svg className={styles.sun} viewBox="0 0 46 46" data-warm={time !== undefined} aria-hidden="true">
        {hour < 19 ? (
          <>
            <path d="M23 1.5v5M23 39.5v5M1.5 23h5M39.5 23h5M7.8 7.8l3.6 3.6M34.6 34.6l3.6 3.6M38.2 7.8l-3.6 3.6M11.4 34.6l-3.6 3.6" />
            <circle cx="23" cy="23" r="12.4" />
            <path className={styles.pencil} d="M14.6 27.6l9.6-13M18.8 32.4l12.8-17.4M25.4 32.8l8-10.8" />
          </>
        ) : (
          <path className={styles.moon} d="M28.5 10.5a13.5 13.5 0 1 0 8 21.8A12 12 0 0 1 28.5 10.5Z" />
        )}
      </svg>
      <input
        type="range"
        min={FIRST}
        max={LAST}
        step={0.25}
        value={hour}
        aria-label="Time of day"
        aria-valuetext={time ? capital(time) : "The whole day"}
        onChange={({ target }) => onMove(Number(target.value))}
        onPointerDown={() => setHeld(true)}
        onPointerUp={() => setHeld(false)}
        onPointerCancel={() => setHeld(false)}
      />
      {(Object.keys(SUN) as Time[]).map((one) => (
        <button
          key={one}
          type="button"
          aria-pressed={one === time}
          style={{ "--way": wayTo(SUN[one]) } as CSSProperties}
          onClick={() => onPick(one)}
        >
          <span>{capital(one)}</span>
        </button>
      ))}
    </div>
  );
}
