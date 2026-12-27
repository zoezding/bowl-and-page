import { useRef, useState } from "react";
import { Link } from "react-router";
import styles from "./Almanac.module.css";
import { addressOfSection, type Chapter } from "./book";
import figure from "./Figure.module.css";
import { Glass } from "./Glass";
import { Headline } from "./Headline";
import { Hours } from "./Hours";
import { Nutrients } from "./Nutrients";
import { Package } from "./Package";

type Drawn = NonNullable<Chapter["figure"]>;

/** What each picture gets. `now` is what they tapped last. */
export interface FigureProps {
  drawn: Drawn;
  now?: Drawn["asks"][number];
  onAsk: (name: string) => void;
}

const kinds: Record<Drawn["kind"], (props: FigureProps) => React.ReactNode> = {
  nutrients: Nutrients,
  hours: Hours,
  glass: Glass,
  package: Package,
  headline: Headline,
};

interface Props {
  drawn: Drawn;
  /** Every section of the book, by its id. */
  names: Map<string, string>;
  onClose: () => void;
}

/** A picture to play with, and under it the same in words. */
export function Figure({ drawn, names, onClose }: Props) {
  const [name, setName] = useState(drawn.start ? undefined : drawn.asks[0]?.name);
  const now = drawn.asks.find((ask) => ask.name === name);
  const Picture = kinds[drawn.kind];

  // Whoever opened it from the keyboard starts at its first button.
  const isOpened = useRef(false);
  const start = (stage: HTMLDivElement | null) => {
    if (!stage || isOpened.current) return;
    isOpened.current = true;
    stage.querySelector<HTMLElement>("button, input")?.focus({ preventScroll: true });
  };

  return (
    <>
      <div ref={start} className={figure.stage}>
        <Picture drawn={drawn} now={now} onAsk={setName} />
      </div>
      <div className={styles.said}>
        <div className={figure.says} role="status" data-many={now && now.says.length > 1}>
          {(now?.says ?? [drawn.start]).map((sentence) => (
            <p key={sentence}>{sentence}</p>
          ))}
        </div>
        {drawn.note && <p className={figure.note}>{drawn.note}</p>}
        <div className={styles.more}>
          {now?.leadsTo && (
            <Link className={styles.quiet} to={addressOfSection(now.leadsTo)}>
              Read {names.get(now.leadsTo)}
            </Link>
          )}
          <button type="button" className={styles.quiet} onClick={onClose}>
            Back to the chapter
          </button>
        </div>
      </div>
    </>
  );
}
