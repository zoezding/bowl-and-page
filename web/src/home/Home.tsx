import { useQueryClient } from "@tanstack/react-query";
import {
  type CSSProperties,
  type PointerEvent,
  useEffect,
  useMemo,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import { Link, Navigate } from "react-router";
import { isOnlyTheBook } from "../api/onlyTheBook";
import type { Schemas } from "../api/server";
import { GitHubLink } from "../frame/GitHubLink";
import { pictureOf } from "../pictures";
import { useFromGoogle } from "../signIn/fromGoogle";
import { OpenInBrowser } from "../today/OpenInBrowser";
import { writtenAtTheTable } from "../today/Today";
import { TwoTicks } from "../today/TwoTicks";
import { useWriting } from "../today/writing";
import { foods, type FoodId } from "./foods";
import styles from "./Home.module.css";
import { hourNow } from "../frame/hours";
import { calm, Light } from "../frame/light";
import { forEveryone, forFriend, phone, type Places, web } from "./places";
import { Question } from "./Question";
import { asksAbout, foodsIn, toggle } from "./sentence";
import { Table } from "./table";

const smallScreen = matchMedia("(max-width: 719px)");

function useSmallScreen() {
  return useSyncExternalStore(
    (changed) => {
      smallScreen.addEventListener("change", changed);
      return () => smallScreen.removeEventListener("change", changed);
    },
    () => smallScreen.matches,
  );
}

/**
 * The table of food. A guest writes their first entry here, and it leads to the diary. With an invite, there is a
 * seat with their name on it. Until the site is open, nobody can write without one, but they can pick a food.
 */
export function Home({ session, isInChat = false }: { session?: Schemas["Session"]; isInChat?: boolean }) {
  const { ending } = useFromGoogle();
  // A phone has other foods in other places, so it gets a table of its own.
  const isSmall = useSmallScreen();
  return (
    <TableOfFood
      key={isSmall ? "phone" : "web"}
      size={isSmall ? phone : web}
      canWrite={session?.who === "guest"}
      seat={session?.seat}
      isTaken={session?.who === "taken"}
      isFull={session?.left === 0}
      isInChat={isInChat}
      canSignIn={session?.canSignIn ?? false}
      hasNoInvite={ending === "no-invite"}
    />
  );
}

interface Props {
  size: Places;
  canWrite: boolean;
  /** Only with an invite. */
  seat?: Schemas["Seat"];
  /** The invite of this browser belongs to an account. */
  isTaken: boolean;
  /** All three entries were written on another phone. */
  isFull: boolean;
  /** The link was opened inside a chat app, so the table waits for a real browser. */
  isInChat: boolean;
  canSignIn: boolean;
  /** They just tried to sign in. */
  hasNoInvite: boolean;
}

function TableOfFood({ size, canWrite, seat, isTaken, isFull, isInChat, canSignIn, hasNoInvite }: Props) {
  const isWide = size === web;
  const places = useMemo(() => {
    if (seat) return forFriend(size, seat.foods.filter((food): food is FoodId => food in foods));
    return canWrite ? forEveryone(size) : size;
  }, [size, canWrite, seat]);
  const queries = useQueryClient();
  const writing = useWriting({
    isNew: true,
    // From then on they have a diary, and that leads them to Today.
    onWritten: (id) => queries.setQueryData(writtenAtTheTable, id),
  });
  const { words, change, write, busy, isAsking, setAsking, help, note } = writing;
  const frame = useRef<HTMLDivElement>(null);
  const host = useRef<HTMLDivElement>(null);
  const table = useRef<Table>(null);
  // You look down on the table first. Without a name tag to read, you sit down after two seconds.
  // After a reload in the middle of a sentence, they still sit there.
  const [isSeated, setSeated] = useState(() => words !== "" || (!seat && calm()));
  const [picked, setPicked] = useState<FoodId | null>(null);
  const isOnTable = (food: FoodId) => places.foods.some((place) => place.food === food);
  const served = canWrite ? foodsIn(words).filter(isOnTable) : picked ? [picked] : [];
  const isEmpty = served.length === 0;
  const asks = canWrite && !help ? asksAbout(words) : undefined;

  useEffect(() => {
    const home = host.current!;
    const around = frame.current!;
    // In a low window everything gets smaller, down to three quarters.
    const fit = () => {
      const size = around.offsetHeight / places.screen.leastHeight;
      home.style.setProperty("--fit", `${Math.min(1, size)}`);
    };
    fit();
    const all = (part: string) => [...home.querySelectorAll<HTMLElement>(`[data-part="${part}"]`)];
    const hour = hourNow();
    const light = Light.over(home, isWide);
    const made = new Table(
      home,
      {
        plate: all("plate"),
        foods: all("food"),
        shadows: all("shadow"),
        cards: all("card"),
      },
      places,
      light,
      hour,
    );
    table.current = made;

    const sizes = new ResizeObserver(() => {
      fit();
      made.resize();
    });
    sizes.observe(around);
    const sight = new IntersectionObserver((seen) => light?.see(seen.at(-1)!.isIntersecting));
    sight.observe(home);
    const clock = setInterval(() => made.setHour(hourNow()), 5 * 60_000);
    return () => {
      clearInterval(clock);
      sight.disconnect();
      sizes.disconnect();
      made.end();
    };
  }, [places]);

  useEffect(() => table.current?.aim(isSeated, served, asks), [places, isSeated, served.join(), asks]);

  // Daybreak: the light runs from early morning to now. After dark it starts at dusk.
  useEffect(() => table.current?.riseFrom(hourNow() > 19 ? 17.6 : 6.4), [places]);

  useEffect(() => {
    if (isSeated || seat || isTaken) return;
    const sit = setTimeout(() => setSeated(true), 1900);
    return () => clearTimeout(sit);
  }, [isSeated, seat, isTaken]);

  // Now and then a food rocks a little, until something is picked.
  useEffect(() => {
    if (!isEmpty) return;
    const food = isWide ? "mushrooms" : "tomatoes";
    const rock = setInterval(() => document.hidden || table.current?.nudge(food), 6000);
    return () => clearInterval(rock);
  }, [isWide, isEmpty]);

  // A guest sits down, whichever food they touch, and it goes into their sentence. On a taken seat, the
  // plate stays as it is.
  const serve = (food: FoodId) => {
    if (canWrite) {
      setSeated(true);
      if (!busy) change(toggle(words, food));
    } else if (!isTaken) setPicked((now) => (now === food ? null : food));
  };
  const hold = (event: PointerEvent, i: number, food: FoodId) =>
    table.current?.hold(event.nativeEvent, i, () => serve(food));

  // It says there that sign-ups open later.
  if (canWrite && isSeated && isFull) return <Navigate to="/today" replace />;

  return (
    <div ref={frame} className={styles.window}>
      <div
        ref={host}
        className={[
          styles.home,
          isSeated && styles.seated,
          picked && styles.served,
          seat && styles.invited,
          help && styles.hushed,
        ]
          .filter(Boolean)
          .join(" ")}
        onPointerMove={(event) => table.current?.follow(event.nativeEvent)}
      >
        <header className={styles.name}>Bowl &amp; Page</header>
        <div className={styles.links}>
          <nav aria-label="Pages">
            <Link to="/almanac">Almanac</Link>
            {/* A phone has no room for it beside GitHub's mark. */}
            <Link to="/week" className={styles.onlyWide}>
              Week
            </Link>
            {canSignIn && <Link to="/sign-in">Sign in</Link>}
          </nav>
          <GitHubLink />
        </div>
        <main inert={isAsking || isInChat}>
          <div data-part="plate" className={styles.farShadow} aria-hidden="true" />
          <div data-part="plate" className={styles.nearShadow} aria-hidden="true" />
          <div data-part="plate" className={styles.rim} aria-hidden="true" />
          <div data-part="plate" className={styles.plate} />

          <div className={styles.shadows} aria-hidden="true">
            {places.foods.map((place) => (
              <span
                key={place.food}
                data-part="shadow"
                className={styles.shadow}
                style={sizeOf(place)}
              >
                <img src={pictureOf(foods[place.food].picture)} alt="" />
              </span>
            ))}
          </div>

          {seat && isSeated && !help && <NameTag name={seat.name} isBehind />}
          <div className={styles.words}>
            {seat && !isSeated && (
              <>
                <NameTag {...seat} />
                <div className={styles.sit}>
                  <h1>Every bowl has a page</h1>
                  <button className={styles.button} type="button" onClick={() => setSeated(true)}>
                    Sit down
                  </button>
                </div>
              </>
            )}
            {canWrite && (isSeated || !seat) && <Question writing={writing} isWide={isWide} isFriend={!!seat} />}
            {isTaken && <TakenSeat canSignIn={canSignIn} />}
            {!canWrite && !isTaken && !picked && (
              <>
                <h1 className={styles.title}>
                  Every bowl <br />
                  has a page
                </h1>
                <p className={styles.about}>
                  A {isOnlyTheBook ? "small book" : "food diary"} that explains what’s on your plate.
                </p>
                <p className={styles.pick}>Pick anything on the table.</p>
                {hasNoInvite && <p className={styles.later}>Sign-ups open later.</p>}
              </>
            )}
            <div aria-live="polite">
              {picked && (
                <div key={picked} className={styles.answer}>
                  <p className={styles.fact}>{foods[picked].fact}</p>
                  {!isOnlyTheBook && <p className={styles.later}>Sign-ups open later.</p>}
                </div>
              )}
            </div>
          </div>

          <div className={styles.foods} inert={help !== ""}>
            {places.foods.map((place, i) => (
              <button
                key={place.food}
                type="button"
                data-part="food"
                className={styles.food}
                style={sizeOf(place)}
                aria-label={foods[place.food].name}
                aria-pressed={served.includes(place.food)}
                onPointerDown={(event) => hold(event, i, place.food)}
                // `hold` deals with a mouse and a finger, so this is the keyboard.
                onClick={() => table.current?.hasJustDropped || serve(place.food)}
              >
                <img src={pictureOf(foods[place.food].picture)} alt="" draggable={false} />
              </button>
            ))}
            {places.foods.map(({ food }) => (
              <p key={food} data-part="card" className={styles.card} aria-hidden="true">
                {foods[food].question}
              </p>
            ))}
          </div>
        </main>
        {isInChat && (
          <div className={styles.slip}>
            <OpenInBrowser />
          </div>
        )}
        {isAsking && (
          <div className={styles.slip}>
            <TwoTicks
              isMember={false}
              busy={busy}
              onWrite={(start) => write({ start })}
              onBack={() => setAsking(false)}
            />
            {note && (
              <p className={styles.problem} role="alert">
                {note}
              </p>
            )}
          </div>
        )}
        <footer className={styles.note}>
          <span>
            {!isOnlyTheBook && !canWrite && !isTaken && "We’re testing with a few friends right now. "}
            General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
          </span>
          <Link to="/privacy">Privacy policy</Link>
          {!isOnlyTheBook && <Link to="/health-data">Your health data</Link>}
          <a
            href="https://zoeding.com/essays/2026/12/27/my-christmas-with-claude-code/"
            target="_blank"
            rel="noreferrer"
          >
            How it was made
          </a>
        </footer>
      </div>
    </div>
  );
}

interface Tag {
  name: string;
  line?: string;
  /** They sat down, so it stands behind the plate, with only their name. */
  isBehind?: boolean;
}

/** What Zoe wrote on the invite. */
const NameTag = ({ name, line, isBehind = false }: Tag) => (
  <div
    className={styles.tag}
    data-full={name.length > 9 || (line ?? "").length > 90}
    data-behind={isBehind}
  >
    <p className={styles.friend} data-long={name.length > 9}>
      {name}
    </p>
    {line && <p>{line}</p>}
    {!isBehind && <p className={styles.zoe}>Zoe</p>}
  </div>
);

/** An account came with this invite before. It can be theirs, so it doesn't say the name. */
const TakenSeat = ({ canSignIn }: { canSignIn: boolean }) => (
  <>
    <div className={styles.tag} data-taken="true">
      <h1>This seat is taken.</h1>
    </div>
    <div className={styles.taken}>
      <p>Ask Zoe for one of your own.</p>
      {canSignIn && <Link to="/sign-in">Is it yours? Sign in</Link>}
    </div>
  </>
);

/** The table moves the middle of a food's bottom edge, so that point sits at 0, 0. */
function sizeOf({ food, width }: Places["foods"][number]): CSSProperties {
  const height = width * foods[food].ratio;
  return { width, height, marginTop: -height, marginLeft: -width / 2 };
}
