import styles from "./EmptyPage.module.css";
import { useHeading } from "./heading";
import { Top } from "./Top";

/** A page that has its address already. What is on it comes with its own task. */
export function EmptyPage({ title }: { title: string }) {
  const heading = useHeading(title);

  return (
    <div className={styles.page}>
      <Top />
      <main>
        <h1 ref={heading} tabIndex={-1}>
          {title}
        </h1>
      </main>
    </div>
  );
}
