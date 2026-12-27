import { useEffect, useLayoutEffect, useRef } from "react";
import { prefersStillness } from "../stillness";
import styles from "./LongSheet.module.css";
import type { Tab } from "./tabs";

// All pages beside each other, folded like a zigzag. It is after `showFar` in design/canvas/Move-Web.

interface Props {
  tabs: Tab[];
  open: Tab;
  /** A copy of a tab. Nothing for one that nobody has opened yet. */
  pictureOf: (tab: Tab) => HTMLElement | null | undefined;
  onOpen: (tab: Tab) => void;
}

/** How much of a page each picture shows, in the pixels of the page. */
const SHOWN = { width: 620, height: 824 };
const EYE = 1500;

/** The whole sheet. Only on a computer. */
export function StepBack({ tabs, open, pictureOf, onOpen }: Props) {
  const far = useRef<HTMLElement>(null);

  useLayoutEffect(() => {
    const area = far.current!;
    const each = (name: string) => [...area.querySelectorAll<HTMLElement>(`[data-part="${name}"]`)];
    const [pages, labels, floors] = [each("page"), each("label"), each("floor")];
    const pictures = pages.map((page, index) => {
      const picture = pictureOf(tabs[index]!);
      if (!picture) return undefined;
      picture.setAttribute("aria-hidden", "true");
      picture.inert = true;
      picture.classList.add(styles.picture!);
      page.prepend(picture);
      return picture;
    });
    let [width, height] = [0, 0];

    const measure = () => {
      const { bottom, height: header } = document.querySelector("header")!.getBoundingClientRect();
      width = Math.min(330, innerWidth * 0.235);
      height = (SHOWN.height * width) / SHOWN.width;
      const scale = width / SHOWN.width;
      area.style.top = `${Math.max(0, bottom)}px`;
      pages.forEach((page, index) => {
        page.style.width = `${width}px`;
        page.style.height = `${height}px`;
        Object.assign(pictures[index]?.style ?? {}, {
          // Our name and the tabs aren't on it.
          top: `${-header * scale}px`,
          width: `${document.documentElement.clientWidth}px`,
          transform: `scale(${scale})`,
        });
      });
    };

    /** `open` goes from 0, lying flat, to 1. */
    const draw = (open: number) => {
      let [x, z] = [0, 0];
      const folds = pages.map((_, index) => {
        const wanted = index % 2 ? 0 : -96 * open;
        const lean = Math.min(0.9, Math.max(-0.9, (z - wanted) / width));
        const fold = { x, z, angle: Math.asin(lean), across: width * Math.cos(Math.asin(lean)) };
        x += fold.across;
        z -= width * lean;
        return fold;
      });
      folds.forEach(({ x: left, z, angle, across }, index) => {
        const from = left - x / 2;
        const nearer = EYE / (EYE - (z - (Math.sin(angle) * width) / 2));
        const page = pages[index]!;
        page.style.transform =
          `perspective(${EYE}px) translate3d(${from}px, ${-height / 2}px, ${z}px) rotateY(${angle}rad)`;
        page.style.opacity = String(Math.min(1, open * 3));
        page.querySelector<HTMLElement>(`.${styles.shade}`)!.style.opacity = String(
          Math.abs(Math.sin(angle)) * (angle > 0 ? 0.1 : 0.3),
        );
        labels[index]!.style.transform =
          `translate(calc(${(from + across / 2) * nearer}px - 50%), ${height / 2 + 30}px)`;
        labels[index]!.style.opacity = String(open);
        const floor = floors[index]!;
        floor.style.width = `${across * 1.5}px`;
        floor.style.transform = `translate(${(from - across / 4) * nearer}px, ${(height / 2) * nearer - 30}px)`;
        floor.style.opacity = String(open);
      });
    };

    let began: number | undefined;
    let frame = 0;
    const unfold = (now: number) => {
      began ??= now;
      const time = Math.min(1, (now - began) / 800);
      draw(1 - (1 - time) ** 3);
      if (time < 1) frame = requestAnimationFrame(unfold);
    };
    const redraw = () => {
      cancelAnimationFrame(frame);
      measure();
      draw(1);
    };
    measure();
    draw(prefersStillness() ? 1 : 0);
    if (!prefersStillness()) frame = requestAnimationFrame(unfold);
    addEventListener("resize", redraw);
    return () => {
      cancelAnimationFrame(frame);
      removeEventListener("resize", redraw);
    };
  }, []);

  useEffect(() => {
    far.current!.querySelector<HTMLElement>(':scope > * > [aria-current="page"]')?.focus();
    const leave = ({ key }: KeyboardEvent) => key === "Escape" && onOpen(open);
    addEventListener("keydown", leave);
    return () => removeEventListener("keydown", leave);
  }, []);

  return (
    <section ref={far} className={styles.far} aria-label="The whole paper">
      {tabs.map(({ name }) => (
        <div key={name} className={styles.floor} data-part="floor" />
      ))}
      {tabs.map((tab) => (
        <div key={tab.name} className={styles.page} data-part="page">
          <div className={styles.shade} />
          <button
            type="button"
            aria-label={`Open ${tab.name}`}
            aria-current={tab.place === open.place ? "page" : undefined}
            onClick={() => onOpen(tab)}
          />
        </div>
      ))}
      {tabs.map(({ name }) => (
        <div key={name} className={styles.label} data-part="label" aria-hidden="true">
          {name}
        </div>
      ))}
    </section>
  );
}
