import { useEffect, useRef } from "react";
import { useNavigationType } from "react-router";
import styles from "./Almanac.module.css";

interface Props {
  /** A finished section lies on calmer paper. */
  isCalm?: boolean;
  /** The page turns to butter after a right answer. */
  isButter?: boolean;
}

/** The folded paper that every page of the book is printed on. */
export const Paper = ({ isCalm = false, isButter = false }: Props) => (
  <div className={styles.fold} aria-hidden="true">
    <div className={styles.paper} data-calm={isCalm}>
      <div className={styles.wall} />
      <div className={styles.butter} data-on={isButter} />
    </div>
  </div>
);

export const Failed = ({ tryAgain }: { tryAgain: () => void }) => (
  <div className={styles.failed} role="alert">
    <p>The server isn’t answering.</p>
    <button type="button" className={styles.main} onClick={tryAgain}>
      Try again
    </button>
  </div>
);

/** Names the browser tab. After turning a page, the keyboard starts at the heading it returns. */
export function useHeading(title: string) {
  const heading = useRef<HTMLHeadingElement>(null);
  const howWeCame = useNavigationType();

  useEffect(() => {
    document.title = `${title} – Bowl & Page`;
    return () => {
      document.title = "Bowl & Page";
    };
  }, [title]);

  useEffect(() => {
    if (howWeCame === "PUSH") heading.current?.focus({ preventScroll: true });
  }, [howWeCame]);

  return heading;
}
