import { useState } from "react";
import { Top } from "../frame/Top";
import styles from "./OpenInBrowser.module.css";

/**
 * An invite link that was opened inside a chat app. Google doesn't let anyone sign in there, and
 * the entries of the trial would stay behind, so this comes before the first one.
 */
export function OpenInBrowser() {
  const [copied, setCopied] = useState<"not yet" | "yes" | "no">("not yet");

  async function copy() {
    try {
      await navigator.clipboard.writeText(location.href);
      setCopied("yes");
    } catch {
      setCopied("no");
    }
  }

  return (
    <div className={styles.page}>
      <Top />
      <main>
        <h1>Open this in Safari or Chrome</h1>
        <p>You can’t sign in with Google from inside a chat app, and what you write here would stay behind.</p>
        <button className={styles.copy} type="button" onClick={copy}>
          {copied === "yes" ? "Copied" : "Copy the link"}
        </button>
        <p className={styles.small} role="status">
          {copied === "yes" && "Now paste it into Safari or Chrome. Your seat is still there."}
          {copied === "not yet" && "Or use the menu above, if it can open your browser."}
          {copied === "no" && "This app doesn’t let us copy it. Press and hold the link to copy it yourself:"}
        </p>
        {copied === "no" && <p className={styles.link}>{location.href}</p>}
      </main>
    </div>
  );
}
