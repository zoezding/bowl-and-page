import { useState } from "react";

/** What is in the box, and its id from the first try to send it. */
export interface Draft {
  words: string;
  id?: string;
}

const place = "draft";

function read(): Draft {
  try {
    const draft = JSON.parse(sessionStorage.getItem(place) ?? "null");
    if (typeof draft?.words === "string") return draft;
  } catch {
    // Some browsers don't let us keep anything.
  }
  return { words: "" };
}

export function forgetDraft() {
  try {
    sessionStorage.removeItem(place);
  } catch {
    // Then nothing was kept.
  }
}

/**
 * Keeps the box through a reload, and while they sign in with Google. The id stays with the words, so when our
 * answer gets lost and they press again, the entry is still saved once.
 */
export function useDraft() {
  const [draft, setDraft] = useState(read);
  function change(draft: Draft) {
    setDraft(draft);
    // Right away: after the first entry Home is gone, and Today reads the box again.
    try {
      sessionStorage.setItem(place, JSON.stringify(draft));
    } catch {
      // Then it only lasts until they leave.
    }
  }
  return [draft, change] as const;
}
