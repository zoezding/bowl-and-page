import { useEffect, useLayoutEffect, useMemo, useRef, useState, type RefObject } from "react";
import { Link, useNavigate } from "react-router";
import type { Schemas } from "../api/server";
import { DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { PRINT } from "../paper/Paper";
import styles from "./Almanac.module.css";
import { addressOfFood, addressOfSection, useSection, type Chapter, type Food } from "./book";
import { Pile } from "./pile";
import { dateOf, useBadges, useStickers, useWaiting } from "./stickers";
import { isFinished } from "./together";
import { shortDay } from "./where";

type WithPage = Chapter["sections"][number] | Food;
type Badge = WithPage | Schemas["HiddenBadge"];

const addressOf = (badge: WithPage) => ("fact" in badge ? addressOfFood : addressOfSection)(badge.id);

/** The cover: every coloured badge is a sticker on it. A tap lifts one out, and a slip says what it is. */
export function Cover({ chapters, foods }: { chapters: Chapter[]; foods: Food[] }) {
  const stickers = useStickers();
  const { data: badges } = useBadges();
  const navigate = useNavigate();
  const heading = useHeading("Food Almanac");
  const sections = useMemo(() => chapters.flatMap(({ sections }) => sections), [chapters]);
  // In the order they came.
  const mine = useMemo(() => {
    const hidden = badges?.coloured.flatMap(({ hidden }) => hidden ?? []) ?? [];
    const all: Badge[] = [...sections, ...foods, ...hidden];
    return Object.keys(stickers).flatMap((id) => all.filter((badge) => badge.id === id));
  }, [stickers, badges, sections, foods]);
  const [latest] = useWaiting().flatMap(({ id }) => sections.filter((section) => section.id === id));
  const [pickedId, setPicked] = useState<string>();
  const picked = mine.find(({ id }) => id === pickedId);
  const pile = useRef<Pile>(null);
  const slot = useRef<HTMLDivElement>(null);
  // Here and not in Stickers, because the slot has to be on the page first.
  useLayoutEffect(() => pile.current?.lift(picked?.id, slot.current), [picked?.id, mine]);

  const tap = (id: string) => {
    if (id !== picked?.id) setPicked(id);
    // Tap it again to turn to its page.
    else if ("why" in picked) setPicked(undefined);
    else navigate(addressOf(picked));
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
        {isFinished(chapters, stickers) && !badges?.stopped && (
          <Link className={styles.waiting} to="/paper/almanac" state={PRINT}>
            Save the finished book as a PDF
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
        {picked && <Slip key={picked.id} badge={picked} slot={slot} onPutBack={() => setPicked(undefined)} />}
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
      {mine.map((badge) => (
        <button
          key={badge.id}
          type="button"
          data-id={badge.id}
          aria-label={badge.name}
          aria-pressed={badge.id === picked}
          // The pile deals with a mouse and a finger, so this is the keyboard.
          onClick={(event) => event.detail === 0 && onTap(badge.id)}
        >
          <img src={drawingOf(badge.id, "colour")} alt="" draggable={false} />
          {badge.id === picked && !("why" in badge) && <DateStamp date={dateOf(days[badge.id]!)} />}
        </button>
      ))}
    </div>
  );
}

interface SlipProps {
  badge: Badge;
  slot: RefObject<HTMLDivElement | null>;
  onPutBack: () => void;
}

/** What the lifted sticker is about. The sticker itself goes to the slot, on its left edge. */
function Slip({ badge, slot, onPutBack }: SlipProps) {
  const from = useBadges().data?.coloured.find(({ id }) => id === badge.id)?.broughtBy;
  const isFood = "fact" in badge;
  const isHidden = "why" in badge;
  return (
    <div className={styles.lifted} data-slip>
      <div className={styles.about} aria-live="polite">
        <h2>{badge.name}</h2>
        <p>{isHidden ? badge.why : isFood ? badge.fact : <Summary id={badge.id} />}</p>
        {from && (
          <p className={styles.from}>
            {shortDay(from.date)}. “{from.words}”
          </p>
        )}
        {isHidden ? (
          <button
            type="button"
            className={styles.main}
            onClick={({ currentTarget }) => {
              onPutBack();
              // This button goes with the slip, so the keyboard goes on from the sticker.
              const cover = currentTarget.closest("section")!;
              cover.querySelector<HTMLElement>(`[data-id="${badge.id}"]`)!.focus({ preventScroll: true });
            }}
          >
            Put it back
          </button>
        ) : (
          <Link className={styles.main} to={addressOf(badge)}>
            {isFood ? "Look it up in Foods" : "Open its page"}
          </Link>
        )}
      </div>
      <div ref={slot} className={styles.slot} />
    </div>
  );
}

const Summary = ({ id }: { id: string }) => useSection(id).page?.summary;
