import {
  type CSSProperties,
  type PointerEvent,
  useEffect,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import { foods, type FoodId } from "./foods";
import styles from "./Home.module.css";
import { calm, Light } from "./light";
import { phone, type Places, web } from "./places";
import { Table } from "./table";

const pictures = import.meta.glob<string>("./pictures/*.webp", {
  query: "?url",
  import: "default",
  eager: true,
});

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

/** The home page for someone without an invite. They can't write yet, but they can pick a food. */
export function Home() {
  // A phone has other foods in other places, so it gets a table of its own.
  return useSmallScreen() ? (
    <TableOfFood key="phone" places={phone} />
  ) : (
    <TableOfFood key="web" places={web} />
  );
}

function TableOfFood({ places }: { places: Places }) {
  const frame = useRef<HTMLDivElement>(null);
  const host = useRef<HTMLDivElement>(null);
  const table = useRef<Table>(null);
  // You look down on the table first, and sit down after two seconds.
  const [isSeated, setSeated] = useState(calm);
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
    const all = <Part extends Element = HTMLElement>(part: string) => [
      ...home.querySelectorAll<Part>(`[data-part="${part}"]`),
    ];
    const hour = hourNow();
    const light = Light.over(home, places === web);
    const made = new Table(
      home,
      {
        bowl: all("bowl"),
        walls: all<SVGPathElement>("wall"),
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
    if (isSeated) return;
    const sit = setTimeout(() => setSeated(true), 1900);
    return () => clearTimeout(sit);
  }, [isSeated]);

  // Now and then a food rocks a little, until something is picked.
  useEffect(() => {
    if (served) return;
    const food = places === web ? "mushrooms" : "tomatoes";
    const rock = setInterval(() => document.hidden || table.current?.nudge(food), 6000);
    return () => clearInterval(rock);
  }, [places, served]);

  const serve = (food: FoodId) => setServed((now) => (now === food ? null : food));
  const hold = (event: PointerEvent, i: number, food: FoodId) =>
    table.current?.hold(event.nativeEvent, i, () => serve(food));

  return (
    <div ref={frame} className={styles.window}>
      <div
        ref={host}
        className={[styles.home, isSeated && styles.seated, served && styles.served]
          .filter(Boolean)
          .join(" ")}
        onPointerMove={(event) => table.current?.follow(event.nativeEvent)}
      >
        <header className={styles.name}>Bowl &amp; Page</header>
        <main>
          <div data-part="bowl" className={styles.farShadow} />
          <div data-part="bowl" className={styles.nearShadow} />
          <svg className={styles.walls} aria-hidden="true">
            <defs>
              <linearGradient id="bowl-side">
                <stop offset="0" stopColor="#e3ddd1" />
                <stop offset="0.24" stopColor="#fbf9f5" />
                <stop offset="0.6" stopColor="#f1ede5" />
                <stop offset="1" stopColor="#cfc8ba" />
              </linearGradient>
              <linearGradient id="bowl-shade" x2="0" y2="1">
                <stop offset="0.62" stopColor="#8b8371" stopOpacity="0" />
                <stop offset="1" stopColor="#8b8371" stopOpacity="0.42" />
              </linearGradient>
            </defs>
            <path data-part="wall" fill="#bdb5a4" />
            <path data-part="wall" fill="url(#bowl-side)" />
            <path data-part="wall" fill="url(#bowl-shade)" />
            <path data-part="wall" fill="none" stroke="#bdb5a4" strokeWidth="3" />
          </svg>
          <div data-part="bowl" className={styles.opening} />

          <div className={styles.shadows} aria-hidden="true">
            {places.foods.map((place) => (
              <span
                key={place.food}
                data-part="shadow"
                className={styles.shadow}
                style={sizeOf(place)}
              >
                <img src={pictureOf(place.food)} alt="" />
              </span>
            ))}
          </div>

          <div className={styles.words}>
            {!served && (
              <>
                <h1 className={styles.title}>Your meals have something to teach you.</h1>
                <p className={styles.friends}>We’re testing with a few friends right now.</p>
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
                <img src={pictureOf(place.food)} alt="" draggable={false} />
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
          General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.
        </footer>
      </div>
    </div>
  );
}

const pictureOf = (food: FoodId) => pictures[`./pictures/${foods[food].picture}`];

/** The table moves the middle of a food's bottom edge, so that point sits at 0, 0. */
function sizeOf({ food, width }: Places["foods"][number]): CSSProperties {
  const height = width * foods[food].ratio;
  return { width, height, marginTop: -height, marginLeft: -width / 2 };
}
