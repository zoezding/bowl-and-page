import type { CSSProperties } from "react";
import { pictureOf, widthOf } from "../pictures";
import styles from "./Almanac.module.css";
import type { Mat, Section } from "./book";
import { sentenceOf, type Stop } from "./reading";

interface MatsProps {
  section: Section;
  /** What the text has reached. */
  stop: Stop;
  /** A sentence nobody can read yet, so what it names doesn't stand up. */
  hidden?: number;
  /** The sentence under the pointer. */
  pointed: number | null;
  onPoint: (sentence: number | null) => void;
}

/** What the text names, standing on its mats. Each thing stands up when the text reaches it. */
export function Mats({ section, stop, hidden, pointed, onPoint }: MatsProps) {
  // Those that stand up together do it one after another.
  let turn = 0;
  return (
    <div className={styles.mats} data-pointed={pointed !== null}>
      {section.mats.map((mat, index) => (
        <div
          key={index}
          className={styles.mat}
          data-beside={mat.beside}
          style={mat.share ? { flex: `${mat.share} 1 0` } : undefined}
        >
          <ul className={styles.holds}>
            {mat.holds.map((thing) => {
              const sentence = sentenceOf(section.text, thing);
              const isStanding = sentence <= stop.last && sentence !== hidden;
              const delay = isStanding && sentence >= stop.first ? 60 + 70 * turn++ : 0;
              return (
                <li
                  key={thing.word}
                  className={styles.thing}
                  data-standing={isStanding}
                  data-pointed={isStanding && sentence === pointed}
                  onPointerEnter={(event) => event.pointerType === "mouse" && onPoint(sentence)}
                  onPointerLeave={() => onPoint(null)}
                >
                  <span className={styles.pop} style={{ animationDelay: `${delay}ms` }}>
                    <Thing {...thing} />
                  </span>
                </li>
              );
            })}
          </ul>
          <p className={styles.matName}>{mat.name}</p>
        </div>
      ))}
    </div>
  );
}

/** A drawing with its word under it, or a small folded card with only the word. */
function Thing({ word, picture }: Pick<Mat["holds"][number], "word" | "picture">) {
  if (!picture) {
    return (
      <span className={styles.card} data-long={word.length > 12}>
        {word}
      </span>
    );
  }
  // A wide drawing is a little lower, so none looks much larger than the others.
  const width = widthOf(picture);
  const height = Math.min(1, (1.05 / width) ** 0.7);
  return (
    <>
      <img
        src={pictureOf(picture)}
        alt=""
        style={{ "--height": height, "--width": height * width } as CSSProperties}
      />
      <span className={styles.word}>{word}</span>
    </>
  );
}

interface ChoicesProps {
  section: Section;
  crossedOut: string[];
  onChoose: (choice: string) => void;
}

/** The answers to the question, standing on the page. */
export const Choices = ({ section, crossedOut, onChoose }: ChoicesProps) => (
  <div className={styles.choices}>
    {section.choices.map(({ word, picture }, index) => {
      const isOut = crossedOut.includes(word);
      return (
        <button
          key={word}
          type="button"
          className={styles.choice}
          // Not `disabled`, because then the keyboard would lose its place.
          aria-disabled={isOut}
          onClick={() => isOut || onChoose(word)}
        >
          <span className={styles.pop} style={{ animationDelay: `${60 + 70 * index}ms` }}>
            <Thing word={word} picture={picture} />
          </span>
        </button>
      );
    })}
  </div>
);
