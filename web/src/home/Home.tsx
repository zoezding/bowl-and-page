import {
  type CSSProperties,
  type PointerEvent,
  useEffect,
  useMemo,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import { Link, useNavigate } from "react-router";
import type { Schemas } from "../api/server";
import { GitHubLink } from "../frame/GitHubLink";
import { pictureOf } from "../pictures";
import { foods, type FoodId } from "./foods";
import styles from "./Home.module.css";
import { calm, Light } from "./light";
import { phone, type Places, web, withFavourites } from "./places";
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

/** The visitor's own clock. After midnight it goes on counting, so that night stays night. */
function hourNow() {
  const now = new Date();
  const hour = now.getHours() + now.getMinutes() / 60;
  return hour < 6 ? hour + 24 : hour;
}

/**
 * The table of food. Without an invite, nobody can write yet, but they can pick a food. With one,
 * there is a seat with their name on it, and sitting down leads to the diary.
 */
export function Home({ seat }: { seat?: Schemas["Seat"] }) {
  // A phone has other foods in other places, so it gets a table of its own.
  return useSmallScreen() ? (
    <TableOfFood key="phone" size={phone} seat={seat} />
  ) : (
    <TableOfFood key="web" size={web} seat={seat} />
  );
}

function TableOfFood({ size, seat }: { size: Places; seat?: Schemas["Seat"] }) {
  const isWide = size === web;
  const places = useMemo(
    () => withFavourites(size, (seat?.foods ?? []).filter((food): food is FoodId => food in foods)),
    [size, seat],
  );
  const navigate = useNavigate();
  const frame = useRef<HTMLDivElement>(null);
  const host = useRef<HTMLDivElement>(null);
  const table = useRef<Table>(null);
  // You look down on the table first. Without a name tag to read, you sit down after two seconds.
  const [isSeated, setSeated] = useState(() => !seat && calm());
  const [served, setServed] = useState<FoodId | null>(null);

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

  useEffect(() => table.current?.aim(isSeated, served), [places, isSeated, served]);

  // Daybreak: the light runs from early morning to now. After dark it starts at dusk.
  useEffect(() => table.current?.riseFrom(hourNow() > 19 ? 17.6 : 6.4), [places]);

  useEffect(() => {
    if (isSeated || seat) return;
    const sit = setTimeout(() => setSeated(true), 1900);
    return () => clearTimeout(sit);
  }, [isSeated, seat]);

  // Now and then a food rocks a little, until something is picked.
  useEffect(() => {
    if (served) return;
    const food = isWide ? "mushrooms" : "tomatoes";
    const rock = setInterval(() => document.hidden || table.current?.nudge(food), 6000);
    return () => clearInterval(rock);
  }, [isWide, served]);

  // Whoever has a seat sits down, whichever food they touch.
  const serve = (food: FoodId) =>
    seat ? navigate("/today") : setServed((now) => (now === food ? null : food));
  const hold = (event: PointerEvent, i: number, food: FoodId) =>
    table.current?.hold(event.nativeEvent, i, () => serve(food));

  return (
    <div ref={frame} className={styles.window}>
      <div
        ref={host}
        className={[
          styles.home,
          isSeated && styles.seated,
          served && styles.served,
          seat && styles.invited,
        ]
          .filter(Boolean)
          .join(" ")}
        onPointerMove={(event) => table.current?.follow(event.nativeEvent)}
      >
        <header className={styles.name}>Bowl &amp; Page</header>
        <div className={styles.links}>
          <nav aria-label="Pages">
            <Link to="/almanac">Almanac</Link>
          </nav>
          <GitHubLink />
        </div>
        <main>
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

          <div className={styles.words}>
            {seat && <NameTag seat={seat} />}
            {!seat && !served && (
              <>
                <h1 className={styles.title}>
                  Every bowl <br />
                  has a page
                </h1>
                <p className={styles.about}>A food diary that explains what’s on your plate.</p>
                <p className={styles.pick}>Pick anything on the table.</p>
              </>
            )}
            <div aria-live="polite">
              {served && (
                <div key={served} className={styles.answer}>
                  <p className={styles.fact}>{foods[served].fact}</p>
                  <p className={styles.later}>Sign-ups open later.</p>
                </div>
              )}
            </div>
          </div>

          <div className={styles.foods}>
            {places.foods.map((place, i) => (
              <button
                key={place.food}
                type="button"
                data-part="food"
                className={styles.food}
                style={sizeOf(place)}
                aria-label={foods[place.food].name}
                aria-pressed={served === place.food}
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
        <footer className={styles.note}>
          <span>
            {!seat && "We’re testing with a few friends right now. "}
            General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
          </span>
          <Link to="/privacy">Privacy policy</Link>
          <Link to="/health-data">Your health data</Link>
        </footer>
      </div>
    </div>
  );
}

/** What Zoe wrote on the invite. */
const NameTag = ({ seat: { name, line } }: { seat: Schemas["Seat"] }) => (
  <>
    <div className={styles.tag} data-full={name.length > 9 || (line ?? "").length > 90}>
      <p className={styles.friend} data-long={name.length > 9}>
        {name}
      </p>
      {line && <p>{line}</p>}
      <p className={styles.zoe}>Zoe</p>
    </div>
    <div className={styles.sit}>
      <h1>Every bowl has a page</h1>
      <Link to="/today">Sit down</Link>
    </div>
  </>
);

/** The table moves the middle of a food's bottom edge, so that point sits at 0, 0. */
function sizeOf({ food, width }: Places["foods"][number]): CSSProperties {
  const height = width * foods[food].ratio;
  return { width, height, marginTop: -height, marginLeft: -width / 2 };
}
