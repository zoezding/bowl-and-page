import type { Schemas } from "../api/server";
import { drawingOf } from "../badges/drawings";
import folds from "./Folds.module.css";

type EntryBadge = Schemas["EntryBadge"];

/** A badge as they have it: in colour, or still in pencil. */
export const BadgePicture = ({ id, name, coloured }: EntryBadge) => (
  <img
    src={drawingOf(id, coloured ? "colour" : "outline")}
    alt={coloured ? name : `${name}, not coloured in yet`}
  />
);

/** Side by side in front of the wall, only to look at. */
export const BadgeRow = ({ badges }: { badges: EntryBadge[] }) => (
  <div className={folds.standing}>
    {badges.map((badge) => (
      <BadgePicture key={badge.id} {...badge} />
    ))}
  </div>
);
