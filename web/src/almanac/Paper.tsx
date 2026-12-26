import styles from "./Almanac.module.css";

export { useHeading } from "../frame/heading";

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
