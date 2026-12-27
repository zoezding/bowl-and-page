import styles from "./Kept.module.css";

interface Props {
  question: string;
  onTakeOut: () => void;
}

/** The question they keep from last week, on a slip of paper. */
export function Kept({ question, onTakeOut }: Props) {
  return (
    <aside className={styles.kept} aria-label="Kept from Week">
      <p className={styles.question}>{question}</p>
      <p>
        Here until Sunday.{" "}
        <button type="button" onClick={onTakeOut}>
          Take it out
        </button>
      </p>
    </aside>
  );
}
