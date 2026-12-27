import styles from "./Almanac.module.css";

interface Props {
  /** A finished section lies on calmer paper. */
  isCalm?: boolean;
  /** After a challenge with four right, the whole page lies flat and turns butter. */
  isFlat?: boolean;
}

/** The folded paper that every page of the book is printed on. */
export const Paper = ({ isCalm = false, isFlat = false }: Props) => (
  <div className={styles.fold} aria-hidden="true">
    <div className={styles.paper} data-calm={isCalm} data-flat={isFlat}>
      <div className={styles.wall} />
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
