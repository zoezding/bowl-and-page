import { drawingOf } from "../badges/drawings";
import type { Brought } from "./days";
import folds from "./Folds.module.css";

export const BadgePicture = ({ id, name, coloured }: Brought) => (
  <img
    src={drawingOf(id, coloured ? "colour" : "outline")}
    alt={coloured ? name : `${name}, not coloured in yet`}
  />
);

/** Side by side in front of the wall, only to look at. */
export const BadgeRow = ({ badges }: { badges: Brought[] }) => (
  <div className={folds.standing}>
    {badges.map((badge) => (
      <BadgePicture key={badge.id} {...badge} />
    ))}
  </div>
);
