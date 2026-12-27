import type { CSSProperties } from "react";
import { pictureOf, widthOf } from "../pictures";
import styles from "./Almanac.module.css";
import type { Mat, Section } from "./book";
import { Movable } from "./Movable";
import { sentenceOf } from "./reading";

/** Something, the mat it is on, and whether it stands there yet. */
export interface Standing {
  thing: Mat["holds"][number];
  mat: number;
  isStanding: boolean;
  /** Those that stand up together do it one after another. In milliseconds. */
  delay: number;
  /** The sentence that talks about it. */
  sentence?: number;
}

/** Everything the text talks about. Only what is under the green pencil still waits. */
export function standingIn(section: Section, hidden?: number): Standing[] {
  let turn = 0;
  return section.mats.flatMap((mat, index) =>
    mat.holds
      .filter((thing) => !thing.practice)
      .map((thing) => {
        const sentence = sentenceOf(section.text, thing);
        return { thing, mat: index, isStanding: sentence !== hidden, delay: 60 + 70 * turn++, sentence };
      }),
  );
}

/**
 * For the `ref` of a stage. Makes what stands on it smaller, until all of it fits on the page
 * between the title and the words. A page on a phone is as long as it has to be, so nothing
 * changes there.
 */
export function makeRoom(stage: HTMLDivElement | null) {
  if (!stage) return;
  const fit = () => {
    const { top } = stage.getBoundingClientRect();
    const mats = stage.firstElementChild!;
    for (let room = 1; room > 0.4; room -= 0.04) {
      stage.style.setProperty("--room", room.toFixed(2));
      // A card leans a little, so its corner may stick out.
      const isWide = mats.scrollWidth > mats.clientWidth + 4;
      if (mats.getBoundingClientRect().top >= top && !isWide) break;
    }
  };
  const sizes = new ResizeObserver(fit);
  sizes.observe(stage);
  // Words are wider or narrower once the font is there.
  document.fonts.ready.then(fit);
  return () => sizes.disconnect();
}

interface MatsProps {
  mats: Mat[];
  standing: Standing[];
  /** The sentence under the pointer. */
  pointed?: number | null;
  onPoint?: (sentence: number | null) => void;
  /** Something is held, so a mat can be tapped. */
  isHolding?: boolean;
  /** Only there while things are put back. */
  onTapMat?: (mat: number) => void;
}

/** The mats and what stands on them. What doesn't stand yet keeps its room, so nothing jumps. */
export const Mats = ({ mats, standing, pointed = null, onPoint, isHolding, onTapMat }: MatsProps) => (
  <div className={styles.mats} data-pointed={pointed !== null} data-holding={isHolding}>
    {mats.map((mat, index) => (
      <div
        key={index}
        className={styles.mat}
        data-beside={mat.beside}
        data-drop={onTapMat && index}
        style={mat.share ? { flex: `${mat.share} 1 0` } : undefined}
        // The name is a button, and its clicks arrive here too.
        onClick={onTapMat && (() => onTapMat(index))}
      >
        <ul className={styles.holds}>
          {standing
            .filter((one) => one.mat === index)
            .map(({ thing, isStanding, delay, sentence }) => (
              <li
                key={thing.word}
                className={styles.thing}
                data-standing={isStanding}
                data-pointed={isStanding && sentence !== undefined && sentence === pointed}
                onPointerEnter={(event) =>
                  event.pointerType === "mouse" && sentence !== undefined && onPoint?.(sentence)
                }
                onPointerLeave={() => onPoint?.(null)}
              >
                <span className={styles.pop} style={{ animationDelay: `${delay}ms` }}>
                  <Thing {...thing} />
                </span>
              </li>
            ))}
        </ul>
        <p className={styles.matName}>
          {onTapMat ? (
            <button type="button" aria-disabled={!isHolding}>
              {mat.name}
            </button>
          ) : (
            mat.name
          )}
        </p>
      </div>
    ))}
  </div>
);

/** A drawing with its word under it, or a small folded card with only the word. */
export function Thing({ word, picture }: { word: string; picture?: string }) {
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
        draggable={false}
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

/** The answers to the question. */
export const Choices = ({ section, crossedOut, onChoose }: ChoicesProps) => (
  <div className={styles.choices}>
    {section.choices.map(({ word, picture }, index) => (
      <Movable
        key={word}
        className={styles.choice!}
        isOut={crossedOut.includes(word)}
        onTap={() => onChoose(word)}
        onDrop={() => onChoose(word)}
      >
        <span className={styles.pop} style={{ animationDelay: `${60 + 70 * index}ms` }}>
          <Thing word={word} picture={picture} />
        </span>
      </Movable>
    ))}
  </div>
);
