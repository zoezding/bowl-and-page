import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties } from "react";
import { Link } from "react-router";
import { useHeading } from "../frame/heading";
import { usePageLight } from "../frame/PageLight";
import { pictureOf, widthOf } from "../pictures";
import { glide, prefersStillness } from "../stillness";
import book from "./Almanac.module.css";
import { inParagraphs, steps, waitAfter } from "./ending";
import { hop } from "./hop";
import styles from "./LastPage.module.css";
import { Paper } from "./Paper";

/**
 * The end of the book. Tap the bowl and it gets smaller, while the ending grows by a paragraph. After the last one
 * the bowl is the full stop.
 */
export function LastPage({ closing }: { closing: string[] }) {
  const heading = useHeading("The last page");
  const paragraphs = inParagraphs(closing);
  const last = paragraphs.length - 1;
  const [shown, setShown] = useState(() => (prefersStillness() ? last : 0));
  /** The bowl is where the last full stop goes. */
  const [hasLanded, setLanded] = useState(prefersStillness);
  /** They tapped, so the bowl waits for their hand. */
  const [isTheirs, setTheirs] = useState(false);
  const { size, hour } = steps[shown]!;
  usePageLight(hour);

  const bowl = useRef<HTMLImageElement>(null);
  const button = useRef<HTMLButtonElement>(null);
  /** The one that came last. */
  const paragraph = useRef<HTMLDivElement>(null);
  const stop = useRef<HTMLSpanElement>(null);
  const ways = useRef<HTMLDivElement>(null);
  const onward = useRef<HTMLAnchorElement>(null);
  /** They used the bowl, or "Start again". */
  const hadFocus = useRef(false);
  const isFlying = shown === last && !hasLanded;

  // With the last paragraph it leaves the table.
  useLayoutEffect(() => {
    if (!isFlying) return;
    return hop(bowl.current!, stop.current!, () => {
      hadFocus.current = button.current === document.activeElement;
      setLanded(true);
    });
  }, [isFlying]);

  // The button they pressed is gone, so the keyboard needs a new place.
  useEffect(() => {
    if (!hadFocus.current) return;
    hadFocus.current = false;
    (hasLanded ? onward : button).current!.focus({ preventScroll: true });
    if (hasLanded) ways.current!.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [hasLanded]);

  // In a low window the new words can be below its edge.
  useEffect(() => {
    if (shown === 0) return;
    const words = paragraph.current!;
    const timer = setTimeout(() => words.scrollIntoView({ block: "nearest", behavior: glide() }), 300);
    return () => clearTimeout(timer);
  }, [shown]);

  // Nobody taps, so it goes on by itself, but only while someone can see it.
  const wait = isTheirs || shown === last ? undefined : waitAfter(paragraphs[shown]!, shown === 0);
  useEffect(() => {
    if (wait === undefined) return;
    let timer: ReturnType<typeof setTimeout>;
    const start = () => {
      clearTimeout(timer);
      if (!document.hidden) timer = setTimeout(() => setShown(shown + 1), wait);
    };
    start();
    document.addEventListener("visibilitychange", start);
    return () => {
      clearTimeout(timer);
      document.removeEventListener("visibilitychange", start);
    };
  }, [shown, wait]);

  const tap = () => {
    if (shown === last) return;
    setTheirs(true);
    setShown(shown + 1);
  };
  const startAgain = () => {
    setTheirs(true);
    setLanded(false);
    setShown(0);
    hadFocus.current = true;
  };

  return (
    <main
      className={`${book.book} ${styles.end}`}
      data-landed={hasLanded}
      style={{ "--size": size, "--wide": widthOf("noodles") } as CSSProperties}
    >
      <Paper />
      <div className={book.head} data-opening="true">
        <h1 ref={heading} tabIndex={-1}>
          The last page
        </h1>
      </div>

      <div className={styles.table}>
        <button
          ref={button}
          type="button"
          className={styles.bowl}
          data-landed={hasLanded}
          aria-label="Tap the bowl"
          aria-disabled={shown === last}
          onClick={tap}
        >
          <img ref={bowl} src={pictureOf("noodles")} alt="" draggable={false} data-gone={hasLanded} />
        </button>
      </div>

      <div className={styles.words}>
        {paragraphs.map((text, index) => (
          <div key={index} ref={index === shown ? paragraph : undefined}>
            {/* It is there from the start, so nothing jumps, and a screen reader has the whole ending. */}
            <p data-shown={index <= shown}>
              {index < last ? (
                text
              ) : (
                <>
                  {text.slice(0, -1)}
                  <span ref={stop} className={styles.stop} onClick={hasLanded ? startAgain : undefined}>
                    .
                  </span>
                </>
              )}
            </p>
            {index === shown + 1 && (shown === 0 || isTheirs) && (
              <div className={styles.how}>
                {shown === 0 ? (
                  "Tap the bowl."
                ) : (
                  <button type="button" className={book.quiet} onClick={() => setTheirs(false)}>
                    Show me
                  </button>
                )}
              </div>
            )}
          </div>
        ))}
        <div ref={ways} className={styles.ways} data-shown={hasLanded}>
          <Link ref={onward} className={book.main} to="/almanac/cover">
            Close the book
          </Link>
          <button type="button" className={book.quiet} onClick={startAgain}>
            Start again
          </button>
        </div>
      </div>
    </main>
  );
}
