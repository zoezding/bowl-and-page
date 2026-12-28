import { type FormEvent, useState } from "react";
import { Link } from "react-router";
import type { Schemas } from "../api/server";
import { useSession } from "../api/session";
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

/**
 * Nothing is sent before both are ticked. Once the site is open to everyone, they first say where they live, and
 * whoever lives somewhere else sends nothing at all.
 */
export function TwoTicks({ isMember, busy, button = "Write it down", onWrite, onBack }: Props) {
  const asksWhere = useSession().data?.isOpen ?? false;
  const [country, setCountry] = useState<Schemas["Country"] | "elsewhere" | "">("");
  const [adult, setAdult] = useState(false);
  const [ai, setAI] = useState(false);
  const isAway = country === "elsewhere";

  function submit(event: FormEvent) {
    event.preventDefault();
    if (isAway) return;
    const timeZone = Intl.DateTimeFormat().resolvedOptions().timeZone ?? "";
    onWrite({ adult, ai, timeZone, livesIn: country || undefined });
  }

  return (
    <form className={styles.slip} onSubmit={submit} aria-labelledby="ticks">
      <h2 id="ticks">{isAway ? "Not open where you live yet" : "Two ticks before your first entry"}</h2>
      {asksWhere && (
        <div className={styles.where}>
          <label htmlFor="country">I live in</label>
          <select
            id="country"
            value={country}
            onChange={(event) => setCountry(event.target.value as typeof country)}
            autoFocus={onBack !== undefined}
          >
            <option value="">Choose a country</option>
            <option value="canada">Canada</option>
            <option value="united_states">United States</option>
            <option value="elsewhere">Somewhere else</option>
          </select>
        </div>
      )}
      {isAway ? (
        <p className={styles.away} role="status">
          Bowl &amp; Page is only open in Canada and the United States for now. The{" "}
          <Link to="/almanac">Food Almanac</Link> is open to everyone.
        </p>
      ) : (
        <>
          <label>
            <input
              type="checkbox"
              checked={adult}
              onChange={(event) => setAdult(event.target.checked)}
              autoFocus={onBack !== undefined && !asksWhere}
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
        </>
      )}
      {(!isAway || onBack) && (
        <div>
          {!isAway && (
            <button
              className={styles.write}
              type="submit"
              disabled={!adult || !ai || (asksWhere && !country) || busy}
            >
              {button}
            </button>
          )}
          {onBack && (
            <button type="button" onClick={onBack}>
              Go back
            </button>
          )}
        </div>
      )}
    </form>
  );
}
