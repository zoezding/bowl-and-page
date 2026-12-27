import styles from "./Badge.module.css";
import { useDrawings } from "./drawings";
import { PencilBadge } from "./PencilBadge";

interface Props {
  id: string;
  name: string;
  /** "now" lets the pencil do it. "already" shows the end at once, and "stamped" without its rays. */
  coloured: "no" | "now" | "already" | "stamped";
  /** The day on its stamp. The badge of a food has none, and no rays either. */
  date?: Date;
  onColoured: () => void;
}

/** One badge standing on its own. It is as large as the box around it. */
export function Badge({ id, name, coloured, date, onColoured }: Props) {
  const drawings = useDrawings(id);
  const done = coloured === "already" || coloured === "stamped";
  return (
    <div className={styles.badge}>
      <div className={styles.shadow} />
      {coloured === "already" && date && <Rays />}
      {drawings && (
        <PencilBadge {...drawings} label={name} coloured={done ? "already" : coloured} onColoured={onColoured} />
      )}
      {done && date && <DateStamp date={date} />}
    </div>
  );
}

const Rays = () => (
  <svg className={styles.rays} viewBox="-100 -100 200 200" aria-hidden="true">
    {Array.from({ length: 12 }, (_, index) => (
      <line key={index} y1={-78} y2={index % 2 ? -88 : -95} transform={`rotate(${index * 30 + 8})`} />
    ))}
  </svg>
);

const month = new Intl.DateTimeFormat("en-US", { month: "short" });

/** It sits on the lower right edge of the box around it. */
export const DateStamp = ({ date }: { date: Date }) => (
  <svg
    className={styles.stamp}
    viewBox="0 0 80 80"
    role="img"
    aria-label={`Coloured in on ${month.format(date)} ${date.getDate()}`}
  >
    <circle cx="40" cy="40" r="38" />
    <text x="40" y="30">
      {month.format(date).toUpperCase()}
    </text>
    <text x="40" y="58" className={styles.day}>
      {date.getDate()}
    </text>
  </svg>
);
