import type { ReactNode } from "react";
import { useHeading } from "./heading";
import styles from "./PlainPage.module.css";
import { Top } from "./Top";

interface Props {
  /** In the browser's tab, and on the page when it has no `title`. */
  name: string;
  title?: string;
  children: ReactNode;
}

/** A page with only words on it. */
export function PlainPage({ name, title = name, children }: Props) {
  const heading = useHeading(name);

  return (
    <div className={styles.page}>
      <Top />
      <main>
        <h1 ref={heading} tabIndex={-1}>
          {title}
        </h1>
        {children}
      </main>
    </div>
  );
}
