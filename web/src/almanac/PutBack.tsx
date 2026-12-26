import { useEffect, useRef, useState } from "react";
import styles from "./Almanac.module.css";
import type { Mat, Section } from "./book";
import { Movable } from "./Movable";
import { sentenceOf } from "./reading";
import { Mats, Thing, type Standing } from "./Stage";

type Holding = Mat["holds"][number];

/** At most this many at a time. */
const MOST = 8;

/** Everything on the mats, with the mat it belongs on. When there are more than eight, the fullest mat gives some up. */
function thingsToPut(mats: Mat[]) {
  const things = mats.flatMap((mat, home) => mat.holds.map((thing) => ({ thing, home })));
  while (things.length > MOST) {
    const counts = mats.map((_, mat) => things.filter(({ home }) => home === mat).length);
    const fullest = counts.indexOf(Math.max(...counts));
    things.splice(things.findLastIndex(({ home }) => home === fullest), 1);
  }
  return things;
}

/** Shuffled the same way each time, so nothing gives its place away. */
function shuffled<Item extends { thing: Holding }>(things: Item[]) {
  const place = ({ thing: { word } }: Item, index: number) =>
    (word.length * 7919 + word.charCodeAt(word.length - 1) * 31 + index * 17) % 101;
  return things
    .map((item, index) => ({ item, place: place(item, index) }))
    .sort((a, b) => a.place - b.place)
    .map(({ item }) => item);
}

/** How far someone is with putting things back. */
export function usePutBack(section: Section | null) {
  /** The mat each thing was put on, by its word. */
  const [placed, setPlaced] = useState<Record<string, number>>({});
  /** What they tapped, and what the next mat gets. */
  const [held, setHeld] = useState("");
  const [wrong, setWrong] = useState({ word: "", sentence: "", mistakes: 0 });

  const mats = section?.mats ?? [];
  const things = thingsToPut(mats);
  const waiting = shuffled(things).filter(({ thing }) => placed[thing.word] === undefined);

  const put = (word: string, mat: number) => {
    const one = things.find(({ thing }) => thing.word === word);
    if (!one || !section) return;
    setHeld("");
    // Two mats can have the same name, like the two quarters of the plate. Either will do.
    if (mats[one.home]!.name !== mats[mat]!.name) {
      const sentence = section.text[sentenceOf(section.text, one.thing)]!;
      setWrong({ word, sentence, mistakes: wrong.mistakes + 1 });
      return;
    }
    const isTaken = Object.entries(placed).some(([, other]) => other === mat);
    const twins = mats.flatMap(({ name }, index) => (name === mats[mat]!.name ? [index] : []));
    const free = twins.find((twin) => !Object.values(placed).includes(twin));
    setPlaced({ ...placed, [word]: twins.length > 1 && isTaken && free !== undefined ? free : mat });
    setWrong({ ...wrong, word: "", sentence: "" });
  };

  return {
    things,
    waiting,
    placed,
    held,
    wrong,
    isDone: waiting.length === 0,
    put,
    hold: (word: string) => {
      setHeld(held === word ? "" : word);
      setWrong({ ...wrong, word: "", sentence: "" });
    },
    startOver: () => {
      setPlaced({});
      setHeld("");
      setWrong({ word: "", sentence: "", mistakes: 0 });
    },
  };
}

type PutBackState = ReturnType<typeof usePutBack>;

/** The mats, empty at first. While something is held, a mat can be tapped. */
export function EmptyMats({ section, state }: { section: Section; state: PutBackState }) {
  const { things, placed, held, put } = state;
  const standing: Standing[] = things.map(({ thing, home }) => ({
    thing,
    mat: placed[thing.word] ?? home,
    isStanding: placed[thing.word] !== undefined,
    delay: 0,
  }));
  return (
    <Mats
      mats={section.mats}
      standing={standing}
      isHolding={held !== ""}
      onTapMat={(mat) => held && put(held, mat)}
    />
  );
}

interface TrayProps {
  state: PutBackState;
  isAboutOrder: boolean;
  /** The badge is coloured in already, so no question follows. */
  isFinished: boolean;
}

/** What still waits to be put back. */
export function Tray({ state, isAboutOrder, isFinished }: TrayProps) {
  const { waiting, held, wrong, isDone, hold, put } = state;
  const tray = useRef<HTMLDivElement>(null);

  // Whoever uses the keyboard goes from the thing to the mats, and back to the next thing.
  const before = useRef({ held, left: waiting.length });
  useEffect(() => {
    const was = before.current;
    before.current = { held, left: waiting.length };
    const book = tray.current!.closest("main")!;
    if (held && !was.held) book.querySelector<HTMLElement>("[data-drop] button")?.focus();
    if (!held && was.held && waiting.length > 0) {
      const back = waiting.findIndex(({ thing }) => thing.word === wrong.word);
      tray.current!.querySelectorAll("button")[Math.max(0, back)]?.focus();
    }
  }, [held, waiting.length, wrong.word]);

  return (
    <div>
      <p className={styles.task}>
        {isDone ? "All back." : isAboutOrder ? "Now you. Put them back in order." : "Now you. Put each one back."}
      </p>
      <p className={wrong.sentence ? styles.hint : styles.how} role="status">
        {isDone
          ? !isFinished && "One question colours this page in."
          : wrong.sentence
            ? `Not there. The page says: “${wrong.sentence}”`
            : held
              ? "Now tap the mat it belongs on."
              : "Drag it, or tap it and then its mat."}
      </p>
      <div ref={tray} className={styles.tray}>
        {waiting.map(({ thing }) => (
          <Movable
            key={thing.word}
            className={styles.waiting!}
            isPressed={held === thing.word}
            mistakes={wrong.word === thing.word ? wrong.mistakes : 0}
            onTap={() => hold(thing.word)}
            onDrop={(mat) => put(thing.word, Number(mat))}
          >
            <Thing {...thing} />
          </Movable>
        ))}
      </div>
    </div>
  );
}
