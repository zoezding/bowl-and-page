import { Link } from "react-router";
import type { Schemas } from "../api/server";
import styles from "./Today.module.css";

interface Ways {
  onSave: (saveAs: Schemas["SaveAs"]) => void;
  onNo: () => void;
}

/** The fixed reply to an entry that isn't for the diary, and what they can do then. */
export function NotSaved({ reply, link, offer, onSave, onNo }: Schemas["NotSaved"] & Ways) {
  return (
    <p className={styles.notSaved} role="alert">
      {reply} {link && <Link to={link.to}>{link.name}</Link>}{" "}
      {offer && <SaveAnyway offer={offer} onSave={onSave} onNo={onNo} />}
    </p>
  );
}

/** For when we got it wrong, or they did eat it. */
export const SaveAnyway = ({ offer, onSave, onNo }: { offer: Schemas["SaveAs"] } & Ways) => (
  <>
    <button type="button" onClick={() => onSave(offer)}>
      {offer === "meal" ? "Yes, save it" : "It is food. Save it anyway"}
    </button>{" "}
    {offer === "meal" && (
      <button type="button" onClick={onNo}>
        No
      </button>
    )}
  </>
);
