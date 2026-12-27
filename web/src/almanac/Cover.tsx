import { useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { Link, useNavigate } from "react-router";
import { Badge } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import styles from "./Almanac.module.css";
import { addressOfSection, useSection, type Chapter } from "./book";
import { Pile } from "./pile";
import { dateOf, useStickers } from "./stickers";

/** The cover: every coloured badge is a sticker on it. */
export function Cover({ chapters }: { chapters: Chapter[] }) {
  const stickers = useStickers();
  const navigate = useNavigate();
  const heading = useHeading("Food Almanac");
  const sections = useMemo(() => chapters.flatMap(({ sections }) => sections), [chapters]);
  // In the order they were coloured in.
  const mine = useMemo(
    () => Object.keys(stickers).flatMap((id) => sections.filter((section) => section.id === id)),
    [stickers, sections],
  );
  const [pickedId, setPicked] = useState<string>();
  const picked = mine.find(({ id }) => id === pickedId) ?? mine.at(-1);

  const tap = (id: string) => {
    // Tap it again to turn to its page.
    if (id === pickedId) navigate(addressOfSection(id));
    else setPicked(id);
  };

  return (
    <main className={styles.cover}>
      <section className={styles.front} aria-label="Cover">
        <h1 ref={heading} tabIndex={-1}>
          Food Almanac
        </h1>
        <p>
          {mine.length === 0
            ? "Stickers land here as you learn."
            : `${mine.length} ${mine.length === 1 ? "sticker" : "stickers"} so far. Tap one, or throw it.`}
        </p>
        <Stickers mine={mine} picked={picked?.id} onTap={tap} />
      </section>

      <section className={styles.beside} aria-label={picked?.name ?? "Next"}>
        {picked ? (
          <Picked key={picked.id} id={picked.id} name={picked.name} day={stickers[picked.id]!} />
        ) : (
          <div className={styles.then}>
            <p>
              <strong>Next, {sections[0]!.name}.</strong>
            </p>
            <Link className={styles.main} to={addressOfSection(sections[0]!.id)}>
              Open that page
            </Link>
          </div>
        )}
      </section>
    </main>
  );
}

interface StickersProps {
  mine: Chapter["sections"];
  picked?: string;
  onTap: (id: string) => void;
}

function Stickers({ mine, picked, onTap }: StickersProps) {
  const pile = useRef<HTMLDivElement>(null);
  const tapped = useRef(onTap);
  useEffect(() => {
    tapped.current = onTap;
  });

  useLayoutEffect(() => {
    const room = pile.current!;
    const elements = [...room.children] as HTMLElement[];
    const made = new Pile(room, elements, 14, (element) => tapped.current(element.dataset.id!));
    return () => made.stop();
  }, [mine]);

  return (
    <div ref={pile} className={styles.pile}>
      {mine.map(({ id, name }) => (
        <button
          key={id}
          type="button"
          data-id={id}
          aria-label={name}
          aria-pressed={id === picked}
          // The pile deals with a mouse and a finger, so this is the keyboard.
          onClick={(event) => event.detail === 0 && onTap(id)}
        >
          <img src={drawingOf(id, "colour")} alt="" draggable={false} />
        </button>
      ))}
    </div>
  );
}

/** The page beside the cover, about one sticker. */
function Picked({ id, name, day }: { id: string; name: string; day: string }) {
  const { page: section } = useSection(id);
  return (
    <>
      <div className={styles.picked}>
        <Badge id={id} name={name} coloured="stamped" date={dateOf(day)} onColoured={() => {}} />
      </div>
      <div className={styles.about} aria-live="polite">
        <h2>{name}</h2>
        <p>{section?.summary}</p>
        <Link className={styles.main} to={addressOfSection(id)}>
          Open its page
        </Link>
        <p className={styles.stays}>
          <strong>Your stickers stay in this browser</strong>
          <br />
          Sign-ups open later.
        </p>
      </div>
    </>
  );
}
