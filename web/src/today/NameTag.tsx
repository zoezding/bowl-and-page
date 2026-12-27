import { useState } from "react";
import type { Schemas } from "../api/server";
import styles from "./NameTag.module.css";

/** What Zoe wrote on the invite, taped to the first page of their diary. */
export function NameTag({ name, line }: Pick<Schemas["Seat"], "name" | "line">) {
  const [isOpen, setOpen] = useState(false);
  return (
    <div className={styles.tag} data-open={isOpen} role="group" aria-label="Your name tag">
      <button type="button" aria-expanded={isOpen} data-long={name.length > 7} onClick={() => setOpen(!isOpen)}>
        {name}
      </button>
      {isOpen && (
        <>
          {line && <p>{line}</p>}
          <p className={styles.zoe}>Zoe</p>
        </>
      )}
    </div>
  );
}
