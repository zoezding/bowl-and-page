import { isValidElement, type ReactNode } from "react";
import styles from "./WithMark.module.css";

// A browser may start a new line between a button and the comma after it. Then the comma stands alone.

/** What stands right after a button: a comma, a full stop, or nothing. */
export const markAt = (text: string) => /^[^\s\p{L}\p{N}]*/u.exec(text)![0];

interface Props {
  children: ReactNode;
  mark: ReactNode;
}

/** A button in a sentence, and its mark. No line ends between the two. */
export const WithMark = ({ children, mark }: Props) => (
  <span className={styles.withMark}>
    {children}
    {mark}
  </span>
);

/** The pieces of a sentence. Every button in it keeps its mark. */
export function keepMarks(pieces: ReactNode[]): ReactNode[] {
  return pieces.map((piece, index) => {
    if (typeof piece === "string") {
      return isValidElement(pieces[index - 1]) ? piece.slice(markAt(piece).length) : piece;
    }
    const after = pieces[index + 1];
    if (!isValidElement(piece) || typeof after !== "string") return piece;
    return (
      <WithMark key={piece.key} mark={markAt(after)}>
        {piece}
      </WithMark>
    );
  });
}
