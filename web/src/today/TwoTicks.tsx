import { type FormEvent, useState } from "react";
import type { Schemas } from "../api/server";
import styles from "./Today.module.css";

interface Props {
  /** Then nothing runs out, and there is no limit. */
  isMember: boolean;
  busy: boolean;
  /** What they press then. */
  button?: string;
  onWrite: (start: Schemas["Start"]) => void;
  /** Without it, the two were there from the start, and not after something they pressed. */
  onBack?: () => void;
}

/** Nothing is sent before both are ticked. */
export function TwoTicks({ isMember, busy, button = "Write it down", onWrite, onBack }: Props) {
  const [adult, setAdult] = useState(false);
  const [ai, setAI] = useState(false);

  function submit(event: FormEvent) {
    event.preventDefault();
    onWrite({ adult, ai, timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone ?? "" });
  }

  return (
    <form className={styles.slip} onSubmit={submit} aria-labelledby="ticks">
      <h2 id="ticks">Two ticks before your first entry</h2>
      <label>
        <input
          type="checkbox"
          checked={adult}
          onChange={(event) => setAdult(event.target.checked)}
          autoFocus={onBack !== undefined}
        />
        I’m 18 or older
      </label>
      <label>
        <input type="checkbox" checked={ai} onChange={(event) => setAI(event.target.checked)} />
        Send what I write to your AI provider, which sorts it into foods and feelings, and sums
        up my week
      </label>
      {!isMember && (
        <p>
          You can write three without an account. Until you sign in, we keep them for seven days, and only
          this browser can open them.
        </p>
      )}
      <div>
        <button className={styles.write} type="submit" disabled={!adult || !ai || busy}>
          {button}
        </button>
        {onBack && (
          <button type="button" onClick={onBack}>
            Go back
          </button>
        )}
      </div>
    </form>
  );
}
