import { useQuery, useQueryClient } from "@tanstack/react-query";
import { type ReactNode, useState } from "react";
import { Navigate, useNavigate } from "react-router";
import { forgetStickers, today } from "../almanac/stickers";
import { get, post, Refused, remove, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { PlainPage } from "../frame/PlainPage";
import { forgetDraft } from "../today/draft";
import styles from "./Settings.module.css";

/** The account, and the two ways to leave. The other rows, and the folded paper, come with task 0.14c. */
export function Settings() {
  const { data: session, isPending } = useSession();
  const isMember = session?.who === "member";
  const { data: settings } = useQuery({
    queryKey: ["settings"],
    queryFn: () => get<Schemas["Settings"]>("/api/settings"),
    enabled: isMember,
  });
  const queries = useQueryClient();
  const navigate = useNavigate();
  const [note, setNote] = useState("");
  /** Before the first press on Delete it is undefined, so nothing takes the focus. */
  const [isAsking, setAsking] = useState<boolean>();
  const [busy, setBusy] = useState(false);

  if (isPending) return null;
  if (!isMember) return <Navigate to="/" replace />;

  /** Whoever uses this computer next finds nothing of the diary, also not by going back. */
  function leaveTo(page: string) {
    forgetDraft();
    queries.clear();
    navigate(page, { replace: true });
  }

  async function signOut() {
    setNote("");
    try {
      await post("/auth/logout", {}, AbortSignal.timeout(15_000));
      leaveTo("/sign-in");
    } catch {
      setNote("You’re still signed in. Check your connection and try again.");
    }
  }

  async function deleteEverything() {
    setNote("");
    setBusy(true);
    try {
      await remove("/api/account", AbortSignal.timeout(15_000));
    } catch (error) {
      // Our answer may have been lost before. Then it's gone, as they wanted.
      if (!(error instanceof Refused && error.status === 404)) {
        setNote("That didn’t work. Check your connection and try again.");
        setBusy(false);
        return;
      }
    }
    forgetStickers();
    leaveTo("/");
  }

  return (
    <PlainPage name="Settings">
      <Row name="Google account" text={settings?.email}>
        <button className={styles.button} type="button" onClick={signOut}>
          Sign out
        </button>
      </Row>
      <Row
        name="Export"
        text="If you lose your Google account, we can’t find your diary for you. Save a copy now and then."
      >
        <a className={styles.button} href="/api/export" download={`bowl-and-page-${today()}.json`}>
          Export everything
        </a>
      </Row>
      {isAsking ? (
        <div className={styles.row} role="group" aria-labelledby="sure">
          <p id="sure">
            <strong>{sure(settings?.entries)}</strong> This can’t be undone.
          </p>
          <div className={styles.answers}>
            <button className={styles.button} type="button" disabled={busy} onClick={deleteEverything}>
              Delete everything
            </button>
            <button className={styles.button} type="button" autoFocus onClick={() => setAsking(false)}>
              Keep my diary
            </button>
          </div>
        </div>
      ) : (
        <Row name="Delete account" text="Removes your account and every entry. It can’t be undone.">
          <button
            className={styles.button}
            type="button"
            autoFocus={isAsking === false}
            onClick={() => setAsking(true)}
          >
            Delete
          </button>
        </Row>
      )}
      <p className={styles.note} role="alert">
        {note}
      </p>
    </PlainPage>
  );
}

const Row = ({ name, text, children }: { name: string; text?: string; children: ReactNode }) => (
  <div className={styles.row}>
    <div>
      <h2>{name}</h2>
      <p>{text}</p>
    </div>
    {children}
  </div>
);

/** The words are in `product/home-and-sign-in.md`. */
function sure(entries?: number) {
  if (entries === 0) return "Delete your diary?";
  if (entries === 1) return "Delete your diary and its one entry?";
  return `Delete your diary and all ${entries ?? ""} entries?`.replace("  ", " ");
}
