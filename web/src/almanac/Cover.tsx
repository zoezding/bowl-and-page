import { useEffect, useLayoutEffect, useMemo, useRef, useState, type RefObject } from "react";
import { Link, useNavigate } from "react-router";
import { DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import styles from "./Almanac.module.css";
import { addressOfFood, addressOfSection, useSection, type Chapter, type Food } from "./book";
import { Pile } from "./pile";
import { dateOf, useBadges, useStickers, useWaiting } from "./stickers";
import { shortDay } from "./where";

type Badge = Chapter["sections"][number] | Food;

const addressOf = (badge: Badge) => ("fact" in badge ? addressOfFood : addressOfSection)(badge.id);

/** The cover: every coloured badge is a sticker on it. A tap lifts one out, and a slip says what it is. */
export function Cover({ chapters, foods }: { chapters: Chapter[]; foods: Food[] }) {
  const stickers = useStickers();
  const navigate = useNavigate();
  const heading = useHeading("Food Almanac");
  const sections = useMemo(() => chapters.flatMap(({ sections }) => sections), [chapters]);
  // In the order they came.
  const mine = useMemo(
    () => Object.keys(stickers).flatMap((id) => [...sections, ...foods].filter((badge) => badge.id === id)),
    [stickers, sections, foods],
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
    if (id === picked?.id) navigate(addressOf(picked));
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
        {picked && <Slip key={picked.id} badge={picked} slot={slot} />}
      </section>
    </main>
  );
}

interface StickersProps {
  mine: Badge[];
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
  badge: Badge;
  slot: RefObject<HTMLDivElement | null>;
}

/** What the lifted sticker is about. The sticker itself goes to the slot, on its left edge. */
function Slip({ badge, slot }: SlipProps) {
  const from = useBadges().data?.coloured.find(({ id }) => id === badge.id)?.broughtBy;
  const isFood = "fact" in badge;
  return (
    <div className={styles.lifted} data-slip>
      <div className={styles.about} aria-live="polite">
        <h2>{badge.name}</h2>
        <p>{isFood ? badge.fact : <Summary id={badge.id} />}</p>
        {from && (
          <p className={styles.from}>
            {shortDay(from.date)}. “{from.words}”
          </p>
        )}
        <Link className={styles.main} to={addressOf(badge)}>
          {isFood ? "Look it up in Foods" : "Open its page"}
        </Link>
      </div>
      <div ref={slot} className={styles.slot} />
    </div>
  );
}

const Summary = ({ id }: { id: string }) => useSection(id).page?.summary;
