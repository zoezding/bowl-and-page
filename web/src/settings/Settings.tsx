import { useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import { Navigate, useNavigate } from "react-router";
import { post } from "../api/server";
import { useSession } from "../api/session";
import { PlainPage } from "../frame/PlainPage";
import { forgetDraft } from "../today/draft";
import styles from "./Settings.module.css";

/** Only signing out, until task 0.14c. */
export function Settings() {
  const { data: session, isPending } = useSession();
  const queries = useQueryClient();
  const navigate = useNavigate();
  const [note, setNote] = useState("");

  if (isPending) return null;
  if (session?.who !== "member") return <Navigate to="/" replace />;

  async function signOut() {
    setNote("");
    try {
      await post("/auth/logout", {}, AbortSignal.timeout(15_000));
    } catch {
      setNote("You’re still signed in. Check your connection and try again.");
      return;
    }
    // Whoever uses this computer next finds nothing of the diary, also not by going back.
    forgetDraft();
    queries.clear();
    navigate("/sign-in", { replace: true });
  }

  return (
    <PlainPage name="Settings">
      <div className={styles.row}>
        <h2>Google account</h2>
        <button className={styles.button} type="button" onClick={signOut}>
          Sign out
        </button>
      </div>
      <p className={styles.note} role="alert">
        {note}
      </p>
    </PlainPage>
  );
}
