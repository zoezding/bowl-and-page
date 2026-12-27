import { useQueryClient } from "@tanstack/react-query";
import { Link } from "react-router";
import { patchOnTheWayOut, type Schemas } from "../api/server";
import styles from "./Today.module.css";

/** Under the box, until they connect our bot or say “Not now”. From then on it is only in Settings. */
export function TelegramLine({ onPutAway }: { onPutAway: () => void }) {
  const queries = useQueryClient();

  function putAway() {
    queries.setQueryData<Schemas["Session"]>(
      ["session"], (session) => session && { ...session, suggestsTelegram: undefined },
    );
    const change: Schemas["SettingsChange"] = { noTelegramLine: true };
    // If it doesn't arrive, the line is there again the next time.
    patchOnTheWayOut("/api/settings", change).catch(() => {});
    onPutAway();
  }

  return (
    <div className={styles.telegram}>
      <p>You can also log by texting our Telegram bot.</p>
      <Link to="/settings/telegram">Set it up</Link>
      <button type="button" onClick={putAway}>
        Not now
      </button>
    </div>
  );
}
