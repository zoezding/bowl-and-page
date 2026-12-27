import { useEffect, useLayoutEffect, useRef, useState, type RefObject } from "react";
import { Link } from "react-router";
import { answerQuestion } from "../api/server";
import { Badge } from "../badges/Badge";
import { glide, prefersStillness } from "../stillness";
import { ActingBadge } from "./ActingBadge";
import styles from "./Almanac.module.css";
import { useAnimation, type Section } from "./book";
import { fly, getReady, land } from "./flight";
import { OneMore, WayToKeep } from "./Keeping";
import { Note, useMargin } from "./Margin";
import { Choices } from "./Stage";
import { dateOf, useBadges, useColourIn, useStickers } from "./stickers";

interface Props {
  section: Section;
  /** The next page that is still in pencil, or the chapter. */
  onward: { address: string; words: string; inSentence: string };
  page: RefObject<HTMLElement | null>;
}

const longDate = new Intl.DateTimeFormat("en-US", { month: "long", day: "numeric" });

/**
 * The right page of a section: its badge, and the question that colours it in.
 * Whatever happens here, the lesson on the left page stays as it is.
 */
export function BadgePage({ section, onward, page }: Props) {
  const { id, name } = section;
  const day = useStickers()[id];
  const colourIn = useColourIn();
  // Early, so the card has its size as soon as the badge acts.
  const { page: animation } = useAnimation(id);

  const [crossedOut, setCrossedOut] = useState<string[]>([]);
  const [hint, setHint] = useState("");
  /** The right answer, once it is given. */
  const [answer, setAnswer] = useState("");
  const [isBusy, setBusy] = useState(false);
  const [isColoured, setColoured] = useState(false);
  /** The badge was in colour before this answer. They can answer as often as they like. */
  const [isAgain, setAgain] = useState(false);
  // It was in colour before they came. Then whoever is signed in finds room to write, until they want the
  // question again.
  const [isFinished] = useState(day !== undefined);
  const [isAskedAgain, setAskedAgain] = useState(false);
  const { data: margin, isLoading, isFetched } = useMargin(id);
  const isFirstTry = isLoading && !isFetched;
  const hasRoom = isFinished && !isAskedAgain && !answer && (isFirstTry || margin?.note !== undefined);
  const isStopped = useBadges().data?.stopped === true;
  /** The badge acts out its lesson: by itself after a right answer, and later when it is tapped. */
  const [isActing, setActing] = useState(false);
  const spot = useRef<HTMLButtonElement>(null);
  const words = useRef<HTMLDivElement>(null);
  const status = useRef<HTMLParagraphElement>(null);

  // The words under the badge make room for its card, or come back up. They glide there.
  const before = useRef({ top: 0, isActing });
  useLayoutEffect(() => {
    const asking = words.current!;
    const now = { top: asking.offsetTop, isActing };
    const moved = before.current.top - now.top;
    if (isActing !== before.current.isActing && moved && !prefersStillness()) {
      asking.animate([{ translate: `0 ${moved}px` }, { translate: "0" }], {
        duration: 500,
        easing: "cubic-bezier(0.3, 1, 0.4, 1)",
      });
    }
    before.current = now;
  });

  // The choices are gone after the right answer, so the keyboard needs a new place.
  // On a phone the badge comes in above the question, so bring it into view.
  useEffect(() => {
    if (!answer) return;
    words.current?.focus({ preventScroll: true });
    page.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [answer, page]);

  useEffect(() => {
    if (hint) status.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [hint, crossedOut]);

  // First the stamp comes down. Then a copy flies to the contents, and the badge begins.
  const willFly = useRef(false);
  useEffect(() => {
    if (!isColoured) return;
    let stop = () => {};
    const start = setTimeout(() => {
      if (willFly.current) stop = fly(id, spot.current!);
    }, 600);
    const wait = setTimeout(
      () => setActing(true),
      prefersStillness() ? 0 : willFly.current ? 1500 : isAgain ? 600 : 900,
    );
    return () => {
      clearTimeout(start);
      clearTimeout(wait);
      stop();
    };
  }, [isColoured, isAgain, id]);

  // They left before it landed.
  useEffect(() => land, []);

  async function choose(choice: string) {
    if (isBusy) return;
    setBusy(true);
    // The margin may still come, and must not take the question away now.
    setAskedAgain(true);
    try {
      const { timeZone } = Intl.DateTimeFormat().resolvedOptions();
      const reply = await answerQuestion({ badge: id, choice, timeZone });
      if (reply.right) {
        await colourIn(id, reply.kept);
        setAnswer(choice);
        setHint("");
        setAgain(day !== undefined);
        // The first day stays on its stamp, and the sticker is in the contents already.
        willFly.current = day === undefined && getReady(id);
        if (day !== undefined) setColoured(true);
      } else {
        setCrossedOut([...crossedOut, choice]);
        setHint(reply.hint ?? "");
      }
    } catch {
      setHint("The server isn’t answering. Try that answer again in a moment.");
    } finally {
      setBusy(false);
    }
  }

  function startOver() {
    setAskedAgain(true);
    setAnswer("");
    setCrossedOut([]);
    setColoured(false);
    setActing(false);
    words.current?.focus({ preventScroll: true });
  }

  const next = (
    <Link className={styles.main} to={onward.address}>
      {onward.words}
    </Link>
  );
  const again = (
    <button type="button" className={styles.quiet} onClick={startOver}>
      Answer again
    </button>
  );

  return (
    <section
      ref={page}
      className={styles.badgePage}
      aria-label="Its badge"
      tabIndex={-1}
      data-coloured={day !== undefined}
      data-acting={isActing}
      data-again={isAgain && answer !== ""}
    >
      <div className={styles.ground} aria-hidden="true">
        <div className={styles.butter} data-on={answer !== ""} />
      </div>

      <button
        ref={spot}
        type="button"
        className={styles.spot}
        aria-label={day ? `Watch ${name}` : `${name}, still in pencil`}
        disabled={!day || isActing}
        onClick={() => setActing(true)}
      >
        <Badge
          id={id}
          name={name}
          coloured={!day ? "no" : !answer || isAgain ? "stamped" : isColoured ? "already" : "now"}
          date={dateOf(day ?? "")}
          onColoured={() => setColoured(true)}
        />
      </button>
      {isActing && (
        <ActingBadge
          id={id}
          name={name}
          words={animation}
          round={spot.current!.offsetHeight}
          onClose={() => setActing(false)}
        />
      )}

      <div ref={words} className={styles.asking} data-margin={hasRoom} tabIndex={-1}>
        {hasRoom ? (
          <>
            {/* In a hard time, nobody asks them about their meals. */}
            <Note section={id} question={isStopped ? undefined : section.margin} note={margin?.note} />
            <div className={styles.ways}>
              {next}
              {again}
            </div>
          </>
        ) : answer ? (
          <>
            <Question text={section.question} answer={answer} />
            <div className={styles.then} data-late={!isAgain}>
              {isAgain ? (
                <p>
                  <strong>Right again.</strong> Coloured in on {longDate.format(dateOf(day!))}.
                </p>
              ) : (
                <OneMore id={id} day={day!} />
              )}
              <div className={styles.ways}>
                {next}
                {!isAgain && <WayToKeep id={id} />}
                {again}
              </div>
            </div>
          </>
        ) : (
          <>
            <Question text={section.question} answer="" />
            <Choices section={section} crossedOut={crossedOut} onChoose={choose} />
            <p ref={status} className={hint ? styles.hint : styles.how} role="status">
              {hint ||
                (day ? (
                  <>
                    Coloured in on {longDate.format(dateOf(day))}. Answer again, or{" "}
                    <Link to={onward.address}>{onward.inSentence}</Link>.
                  </>
                ) : (
                  "Tap the answer, or drag it into the line."
                ))}
            </p>
          </>
        )}
      </div>
    </section>
  );
}

/** The question, with a gap where the answer goes. */
function Question({ text, answer }: { text: string; answer: string }) {
  const [before = "", after = ""] = text.split("____");
  // The gap stays on one line with the word before it and the full stop after it.
  const word = before.trimEnd().split(" ").at(-1)!;
  const start = before.slice(0, before.lastIndexOf(word));
  const [stop] = /^\S*/.exec(after)!;
  return (
    <p className={styles.question}>
      {start}
      <span className={answer ? undefined : styles.together}>
        {word}{" "}
        {answer ? (
          <mark>{answer}</mark>
        ) : (
          <span className={styles.gap} data-drop="blank" role="img" aria-label="blank" />
        )}
        {stop}
      </span>
      {after.slice(stop.length)}
    </p>
  );
}
