import { Component, createRef, type PointerEvent, type ReactNode, useEffect, useSyncExternalStore } from "react";
import { useLocation, useNavigate, useNavigationType } from "react-router";
import { useSession } from "../api/session";
import { prefersStillness } from "../stillness";
import styles from "./LongSheet.module.css";
import { StepBack } from "./StepBack";
import { type Tab, tabAt, useTabs } from "./tabs";
import { copyOf, glide, isTooSlow, layStrip, type Part, slideInstead, type Strip } from "./turning";

/** How long a page may take to have its words, before the paper turns to one without. */
const PATIENCE = 1500;
/** A finger that starts this close to the edge goes back in the browser. */
const EDGE = 24;

// Whether someone stepped back and sees the whole sheet. The button for it is in `Top`.
let isFar = false;
const listeners = new Set<() => void>();

export function stepBack(on: boolean) {
  isFar = on;
  listeners.forEach((listener) => listener());
}

export const useSteppedBack = () =>
  useSyncExternalStore(
    (listener) => {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    () => isFar,
  );

/** Holds every page, and folds the paper across when someone opens another tab. */
export function LongSheet({ children }: { children: ReactNode }) {
  const { pathname, key } = useLocation();
  const { data: session } = useSession();
  // Wherever they go, they are close to the page again.
  useEffect(() => stepBack(false), [key]);
  return (
    <Sheet
      open={tabAt(pathname)}
      tabs={useTabs()}
      who={session?.who}
      isBack={useNavigationType() === "POP"}
      isFar={useSteppedBack()}
      go={useNavigate()}
    >
      {children}
    </Sheet>
  );
}

interface Props {
  /** Missing on a page that isn't on the sheet, such as Home. */
  open?: Tab;
  tabs: Tab[];
  who?: string;
  /** They went back in the browser, which knows how far the page was scrolled. */
  isBack: boolean;
  isFar: boolean;
  go: (address: string) => void;
  children: ReactNode;
}

/** A finger that turns the page. */
interface Swipe {
  pointer: number;
  x: number;
  y: number;
  /** The latest place, to see how fast it goes. */
  lastX: number;
  lastTime: number;
  speed: number;
  /** Once it goes sideways, and there is a page on that side. */
  turn?: Turn;
}

interface Turn {
  to: Tab;
  /** 1 for the next tab, -1 for the one before. */
  direction: number;
  /** Between the two pages: 0 is the left one. */
  position: number;
  /** Missing on a phone that is too slow to draw it. */
  strip?: Strip;
}

class Sheet extends Component<Props> {
  private readonly stage = createRef<HTMLDivElement>();
  /** Only React puts something in here. The paper that turns lies beside it. */
  private readonly pages = createRef<HTMLDivElement>();
  private stop = () => {};
  private top = 0;
  private swipe: Swipe | undefined;
  /** They let go, and the tab the paper turns to is on its way. */
  private letGo: Turn | undefined;
  /** What each tab looked like when someone left it. It shows when they step back. */
  private readonly seen = new Map<number, HTMLElement>();

  private get page() {
    return this.pages.current?.firstElementChild as HTMLElement | null | undefined;
  }

  override getSnapshotBeforeUpdate({ open, who }: Props): Part | null {
    // Whoever uses this browser next doesn't see what the last one wrote.
    if (who !== this.props.who) this.seen.clear();
    if (!open || open.place === this.props.open?.place) return null;
    this.stop();
    const { page } = this;
    if (!page?.querySelector("main")) return null;
    const part = this.sheetOf(page);
    if (who && who === this.props.who) this.seen.set(open.place, part.element.cloneNode(true) as HTMLElement);
    return part;
  }

  override componentDidUpdate(before: Props, _: unknown, old: Part | null) {
    const { open, isBack } = this.props;
    if (before.open?.place === open?.place) return;
    // A new page starts at its top.
    if (before.open && open && !isBack) window.scrollTo(0, 0);
    const swiped = this.letGo;
    this.letGo = undefined;
    const canTurn = before.open && open && !prefersStillness();
    if (canTurn && swiped?.strip && swiped.to.place === open.place) return this.finish(swiped.strip, swiped);
    if (swiped?.strip) this.takeAway(swiped.strip);
    if (canTurn && old) this.turn(old, before.open!, open);
  }

  override componentWillUnmount() {
    this.stop();
  }

  /** A copy of the page, as far down as it is now. */
  private sheetOf(page: HTMLElement): Part {
    const element = document.createElement("div");
    element.className = styles.paper!;
    element.append(copyOf(page).element);
    return { element, above: scrollY, isCut: false };
  }

  private blank(name: string): Part {
    const element = document.createElement("div");
    element.className = styles.blank!;
    element.textContent = name;
    return { element, above: 0, isCut: true };
  }

  /** Lays them below our name and the tabs, which stay where they are. */
  private lay(parts: Part[]) {
    const { page } = this;
    this.top = page ? topOf(page) : this.top;
    const strip = layStrip(parts.map(this.under), document.documentElement.clientWidth, innerHeight - this.top);
    strip.element.classList.add(styles.strip!);
    strip.element.style.top = `${this.top}px`;
    const stage = this.stage.current!;
    stage.append(strip.element);
    stage.dataset.turning = "true";
    return strip;
  }

  private readonly under = (part: Part) => (part.isCut ? part : { ...part, above: part.above + this.top });

  private takeAway(strip: Strip) {
    strip.element.remove();
    delete this.stage.current?.dataset.turning;
  }

  /** From one tab to another. Those in between go by. */
  private turn(old: Part, from: Tab, to: Tab) {
    const direction = Math.sign(to.place - from.place);
    const page = this.page?.querySelector("main");
    const slide = page && slideInstead(page, direction);
    if (slide) {
      this.stop = slide;
      return;
    }
    const between = this.props.tabs.filter(({ place }) => (place - from.place) * (place - to.place) < 0);
    const inOrder = [old, ...between.map(({ name }) => this.blank(name)), this.blank(to.name)];
    if (direction < 0) inOrder.reverse();
    const strip = this.lay(inOrder);
    const last = inOrder.length - 1;
    const [start, goal] = direction > 0 ? [0, last] : [last, 0];
    strip.draw(start);
    this.showNext(strip, start, goal, false);
  }

  /** The finger is gone. Now the page itself takes the place of its name. */
  private finish(strip: Strip, { direction, position }: Turn) {
    this.stage.current!.dataset.turning = "true";
    this.showNext(strip, position, direction > 0 ? 1 : 0, true);
  }

  private showNext(strip: Strip, start: number, goal: number, isLetGo: boolean) {
    const began = performance.now();
    let frame = 0;
    let stopGlide = () => {};
    // A page can still be waiting for its words.
    const wait = () => {
      const { page } = this;
      const isThere = page?.querySelector('main:not([aria-busy="true"])');
      if (!isThere && performance.now() - began < PATIENCE) {
        frame = requestAnimationFrame(wait);
        return;
      }
      if (isThere) {
        const next = this.sheetOf(page!);
        // For what only stands up once the paper lies.
        next.element.dataset.next = "true";
        strip.replace(goal, this.under(next));
      }
      stopGlide = glide(strip, start, goal, isLetGo, () => this.takeAway(strip));
    };
    this.stop = () => {
      cancelAnimationFrame(frame);
      stopGlide();
      this.takeAway(strip);
      this.stop = () => {};
    };
    wait();
  }

  // MARK: On a phone, a finger turns the page

  private readonly onPointerDown = (event: PointerEvent) => {
    // A second finger doesn't change what the first one does.
    if (event.pointerType === "mouse" || !event.isPrimary || this.letGo) return;
    this.swipe = undefined;
    const isInside = event.clientX > EDGE && event.clientX < innerWidth - EDGE;
    if (!isInside || !this.props.open) return;
    if (prefersStillness() || this.props.isFar || belongsToSomethingElse(event.target as Element)) return;
    const { pointerId: pointer, clientX: x, clientY: y, timeStamp } = event;
    this.swipe = { pointer, x, y, lastX: x, lastTime: timeStamp, speed: 0 };
  };

  private readonly onPointerMove = (event: PointerEvent) => {
    const { swipe } = this;
    if (!swipe || event.pointerId !== swipe.pointer) return;
    const across = event.clientX - swipe.x;
    if (!swipe.turn) {
      // Up and down scrolls. Whoever holds still first wants to select a word.
      const isTooLate = event.timeStamp - swipe.lastTime > 400;
      if (isTooLate || Math.abs(event.clientY - swipe.y) > 10) this.swipe = undefined;
      if (!this.swipe || Math.abs(across) < 10) return;
      swipe.turn = this.begin(across < 0 ? 1 : -1);
      if (!swipe.turn) {
        this.swipe = undefined;
        return;
      }
      swipe.x = event.clientX;
      this.stage.current!.setPointerCapture(event.pointerId);
      this.stage.current!.dataset.held = "true";
      getSelection()?.removeAllRanges();
      return;
    }
    const time = event.timeStamp - swipe.lastTime;
    if (time > 0) swipe.speed = 0.6 * swipe.speed + (0.4 * (event.clientX - swipe.lastX)) / time;
    swipe.lastX = event.clientX;
    swipe.lastTime = event.timeStamp;
    const { turn } = swipe;
    const way = Math.min(1, Math.max(0, (-turn.direction * (event.clientX - swipe.x)) / innerWidth));
    turn.position = turn.direction > 0 ? way : 1 - way;
    turn.strip?.draw(turn.position);
  };

  private readonly onPointerUp = (event: PointerEvent) => {
    const { swipe } = this;
    if (!swipe || event.pointerId !== swipe.pointer) return;
    this.swipe = undefined;
    delete this.stage.current!.dataset.held;
    const { turn, speed } = swipe;
    if (!turn) return;
    const { strip, to, direction, position } = turn;
    const way = direction > 0 ? position : 1 - position;
    if (event.type === "pointerup" && (way > 0.3 || -direction * speed > 0.35)) {
      this.letGo = turn;
      this.props.go(to.address);
      return;
    }
    if (!strip) return;
    const stopGlide = glide(strip, position, direction > 0 ? 0 : 1, true, () => this.takeAway(strip));
    this.stop = () => {
      stopGlide();
      this.takeAway(strip);
      this.stop = () => {};
    };
  };

  /** The page on that side only has its name until they let go. */
  private begin(direction: number): Turn | undefined {
    const { open, tabs } = this.props;
    const to = tabs[tabs.findIndex(({ place }) => place === open!.place) + direction];
    const { page } = this;
    if (!to || !page?.querySelector("main")) return undefined;
    this.stop();
    const position = direction > 0 ? 0 : 1;
    if (isTooSlow()) return { to, direction, position };
    const inOrder = [this.sheetOf(page), this.blank(to.name)];
    const strip = this.lay(direction > 0 ? inOrder : inOrder.reverse());
    strip.draw(position);
    return { strip, to, direction, position };
  }

  override render() {
    const { children, open, tabs, isFar, go } = this.props;
    return (
      <div
        ref={this.stage}
        className={styles.sheet}
        data-far={isFar && open !== undefined}
        onPointerDown={this.onPointerDown}
        onPointerMove={this.onPointerMove}
        onPointerUp={this.onPointerUp}
        onPointerCancel={this.onPointerUp}
      >
        <div ref={this.pages} className={styles.pages}>
          {children}
        </div>
        {isFar && open && (
          <StepBack
            tabs={tabs}
            open={open}
            pictureOf={({ place }) =>
              place === open.place ? this.page && copyOf(this.page).element : this.seen.get(place)
            }
            onOpen={(tab) => (tab.place === open.place ? stepBack(false) : go(tab.address))}
          />
        )}
      </div>
    );
  }
}

/** Where the paper begins in the window. Our name and the tabs scroll along with the page. */
const topOf = (page: HTMLElement) => Math.max(0, page.querySelector("header")?.getBoundingClientRect().bottom ?? 0);

/** Something to drag, to write in or to scroll sideways keeps the finger. While they write, the page stays too. */
function belongsToSomethingElse(target: Element) {
  const field = "input, textarea, select";
  if (target.closest(`${field}, dialog`) || document.activeElement?.matches(field)) return true;
  for (let element: Element | null = target; element; element = element.parentElement) {
    const { touchAction, overflowX } = getComputedStyle(element);
    if (touchAction === "none") return true;
    if (/auto|scroll/.test(overflowX) && element.scrollWidth > element.clientWidth + 6) return true;
    if (element.tagName === "MAIN") return false;
  }
  return false;
}
