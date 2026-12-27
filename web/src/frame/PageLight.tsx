import { useQuery } from "@tanstack/react-query";
import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { get, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { hourNow, hourOfLastMeal } from "./hours";
import { Light } from "./light";
import styles from "./PageLight.module.css";

// One layer of light for the whole site, so it goes on when someone opens another page. Home has its own,
// because there it lies on the table.

interface Lit {
  hour?: number;
}

/** What lies in the light right now. A section of the book lies in it together with the book around it. */
const lit: Lit[] = [];
const listeners = new Set<() => void>();
const changed = () => listeners.forEach((listener) => listener());

/** The one that asks for an hour counts. */
const brightest = () => lit.findLast(({ hour }) => hour !== undefined) ?? lit.at(-1);

function listen(listener: () => void) {
  listeners.add(listener);
  return () => void listeners.delete(listener);
}

/** The page that calls this lies in the light. Without an hour, it's the one of their last meal today. */
export function usePageLight(hour?: number) {
  useEffect(() => {
    const mine = { hour };
    lit.push(mine);
    changed();
    return () => {
      lit.splice(lit.indexOf(mine), 1);
      changed();
    };
  }, [hour]);
}

/** A window with leaves by day, and at night a lamp that follows the pointer. A phone gets the plainer one. */
const wide = "(min-width: 861px)";

export function PageLight() {
  const page = useSyncExternalStore(listen, brightest);
  const isOn = page !== undefined;
  const { data: session } = useSession();
  const hasDiary = session?.who === "trial" || (session?.who === "member" && !session.needsTicks);
  // Today asks for them anyway. Anywhere else, once is enough.
  const { data: days } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Schemas["Day"][]>("/api/days"),
    enabled: isOn && hasDiary,
    staleTime: Infinity,
  });
  const [now, setNow] = useState(hourNow);
  const hour = page?.hour ?? hourOfLastMeal(days?.[0]) ?? now;

  const host = useRef<HTMLDivElement>(null);
  const light = useRef<Light>(null);
  const [isWide, setWide] = useState(() => matchMedia(wide).matches);
  const [wasOn, setWasOn] = useState(isOn);
  if (isOn && !wasOn) setWasOn(true);

  useEffect(() => {
    const width = matchMedia(wide);
    const change = () => setWide(width.matches);
    width.addEventListener("change", change);
    const clock = setInterval(() => setNow(hourNow()), 5 * 60_000);
    return () => {
      width.removeEventListener("change", change);
      clearInterval(clock);
    };
  }, []);

  useEffect(() => {
    if (!wasOn) return;
    const layer = host.current!;
    // The whole layer is mixed with the page, not only what is drawn in it.
    layer.style.mixBlendMode = isWide ? "multiply" : "normal";
    const made = Light.over(layer, isWide);
    light.current = made;
    if (!made) return;
    const sizes = new ResizeObserver(() => made.resize(layer.clientWidth, layer.clientHeight));
    sizes.observe(layer);
    const follow = ({ pointerType, clientX, clientY }: PointerEvent) =>
      pointerType === "mouse" && made.follow(clientX, clientY);
    addEventListener("pointermove", follow);
    return () => {
      removeEventListener("pointermove", follow);
      sizes.disconnect();
      made.end();
      light.current = null;
    };
  }, [wasOn, isWide]);

  useEffect(() => light.current?.see(isOn), [isOn, isWide, wasOn]);
  useEffect(() => light.current?.moveTo(hour), [hour, isWide, wasOn]);

  // The light takes some of the contrast away, the most when the sun is low and at night. The small words get
  // darker with it. See `page.css`.
  const kind = !isOn ? undefined : hour < 7.5 || hour > 15 ? "low" : "high";
  useEffect(() => {
    if (kind) document.documentElement.dataset.light = kind;
    return () => void delete document.documentElement.dataset.light;
  }, [kind]);

  return <div ref={host} className={styles.light} data-on={isOn} aria-hidden="true" />;
}
