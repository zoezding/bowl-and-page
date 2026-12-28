import { useState } from "react";
import { useParams } from "react-router";
import { FAILED } from "../api/server";
import { PlainPage } from "../frame/PlainPage";
import styles from "./Settings.module.css";

type Answer = "stopped" | "unknown" | "failed";

const WORDS: Record<Answer, string> = {
  stopped: "Stopped. You won’t get it any more. You can turn it back on in Settings.",
  unknown: "This link doesn’t work any more. If you still get the email, turn it off in Settings.",
  failed: FAILED,
};

/**
 * Where the last link of the email on Mondays leads, for whoever has it, signed in or not. Some mail programs open
 * every link to check it, so nothing stops before someone presses the button.
 */
export function StopEmail() {
  const { key = "" } = useParams();
  const [answer, setAnswer] = useState<Answer>();
  const [isBusy, setBusy] = useState(false);

  async function stop() {
    setBusy(true);
    setAnswer(undefined);
    try {
      const { ok, status } = await fetch(`/emails/stop/${encodeURIComponent(key)}`, {
        method: "POST",
        signal: AbortSignal.timeout(15_000),
      });
      setAnswer(ok ? "stopped" : status === 404 ? "unknown" : "failed");
    } catch {
      setAnswer("failed");
    }
    setBusy(false);
  }

  return (
    <PlainPage name="Email on Mondays">
      {(!answer || answer === "failed") && (
        <>
          <p>It says that your week is ready to read. You can stop it here, without signing in.</p>
          <button className={`${styles.button} ${styles.stop}`} type="button" disabled={isBusy} onClick={stop}>
            Stop this email
          </button>
        </>
      )}
      <p role="status">{answer && WORDS[answer]}</p>
    </PlainPage>
  );
}
