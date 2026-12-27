import { useEffect, useLayoutEffect, useMemo, useRef, useState, type RefObject } from "react";
import { Link, useNavigate } from "react-router";
import { DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import styles from "./Almanac.module.css";
import { addressOfSection, useSection, type Chapter } from "./book";
import { Pile } from "./pile";
import { dateOf, useBadges, useStickers, useWaiting } from "./stickers";
import { onTheSlip } from "./where";

/** The cover: every coloured badge is a sticker on it. A tap lifts one out, and a slip says what it is. */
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
  const [latest] = useWaiting().flatMap(({ id }) => sections.filter((section) => section.id === id));
  const [pickedId, setPicked] = useState<string>();
  const picked = mine.find(({ id }) => id === pickedId);
  const pile = useRef<Pile>(null);
  const slot = useRef<HTMLDivElement>(null);
  // Here and not in Stickers, because the slot has to be on the page first.
  useLayoutEffect(() => pile.current?.lift(picked?.id, slot.current), [picked?.id, mine]);

  const tap = (id: string) => {
    // Tap it again to turn to its page.
    if (id === pickedId) navigate(addressOfSection(id));
    else setPicked(id);
  };

  return (
    <main className={styles.cover}>
      <section
        className={styles.front}
        aria-label="Cover"
        // Anywhere else on the cover puts it back.
        onPointerDown={({ target }) => {
          if (!(target as Element).closest("button, [data-slip]")) setPicked(undefined);
        }}
        onKeyDown={({ key }) => key === "Escape" && setPicked(undefined)}
      >
        <h1 ref={heading} tabIndex={-1}>
          Food Almanac
        </h1>
        <p>
          {mine.length === 0
            ? "Stickers land here as you learn."
            : `${mine.length} ${mine.length === 1 ? "sticker" : "stickers"} so far. Tap one, or throw it.`}
        </p>
        {latest && (
          <Link className={styles.waiting} to={addressOfSection(latest.id)}>
            Still waiting: {latest.name}
          </Link>
        )}
        {mine.length === 0 && !latest && (
          <div className={styles.first}>
            <strong>Next, {sections[0]!.name}.</strong>
            <Link className={styles.main} to={addressOfSection(sections[0]!.id)}>
              Open that page
            </Link>
          </div>
        )}
        <Stickers
          mine={mine}
          days={stickers}
          picked={picked?.id}
          pile={pile}
          onTap={tap}
          onPull={() => setPicked(undefined)}
        />
        {picked && <Slip key={picked.id} id={picked.id} name={picked.name} slot={slot} />}
      </section>
    </main>
  );
}

interface StickersProps {
  mine: Chapter["sections"];
  days: Record<string, string>;
  picked?: string;
  pile: RefObject<Pile | null>;
  onTap: (id: string) => void;
  onPull: () => void;
}

function Stickers({ mine, days, picked, pile, onTap, onPull }: StickersProps) {
  const room = useRef<HTMLDivElement>(null);
  const hands = useRef({ onTap, onPull });
  useEffect(() => {
    hands.current = { onTap, onPull };
  });

  useLayoutEffect(() => {
    const elements = [...room.current!.children] as HTMLElement[];
    pile.current = new Pile(
      room.current!,
      elements,
      14,
      (element) => hands.current.onTap(element.dataset.id!),
      () => hands.current.onPull(),
    );
    return () => pile.current?.stop();
  }, [mine, pile]);

  return (
    <div ref={room} className={styles.pile}>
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
          {id === picked && <DateStamp date={dateOf(days[id]!)} />}
        </button>
      ))}
    </div>
  );
}

interface SlipProps {
  id: string;
  name: string;
  slot: RefObject<HTMLDivElement | null>;
}

/** What the lifted sticker is about. The sticker itself goes to the slot, on its left edge. */
function Slip({ id, name, slot }: SlipProps) {
  const { page: section } = useSection(id);
  const from = useBadges().data?.coloured.find((badge) => badge.id === id)?.broughtBy;
  return (
    <div className={styles.lifted} data-slip>
      <div className={styles.about} aria-live="polite">
        <h2>{name}</h2>
        <p>{section?.summary}</p>
        {from && (
          <p className={styles.from}>
            {onTheSlip(from.date)} “{from.words}”
          </p>
        )}
        <Link className={styles.main} to={addressOfSection(id)}>
          Open its page
        </Link>
      </div>
      <div ref={slot} className={styles.slot} />
    </div>
  );
}
