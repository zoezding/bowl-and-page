import { Fragment, useEffect, useRef, useState, type ReactNode } from "react";
import { Link } from "react-router";
import { answerQuestion } from "../api/server";
import { Badge, DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { prefersStillness } from "../stillness";
import { ActingBadge } from "./ActingBadge";
import styles from "./Almanac.module.css";
import { addressOfChapter, addressOfSection, useSection, type Chapter } from "./book";
import { Crowd } from "./Crowd";
import { Green } from "./Green";
import { Failed, Paper } from "./Paper";
import { EmptyMats, Tray, usePutBack } from "./PutBack";
import { crowdAt, isAboutOrder, stopsOf } from "./reading";
import { Choices, Mats, standingAt } from "./Stage";
import { dateOf, keep, useStickers } from "./stickers";
import { Links, PaperSlip, Sentence, type Slip } from "./Words";

type Step = "read" | "practise" | "question" | "right";

interface Props {
  chapters: Chapter[];
  chapter: Chapter;
  id: string;
}

/** One section: read it, put things back, answer its question, and see its badge coloured in. */
export function SectionPage({ chapters, chapter, id }: Props) {
  const name = chapter.sections.find((section) => section.id === id)!.name;
  const { page: section, hasFailed, tryAgain } = useSection(id);
  const stickers = useStickers();
  const heading = useHeading(name);
  const words = useRef<HTMLDivElement>(null);

  const [step, setStep] = useState<Step>("read");
  /** Which of the reading stops they are at. */
  const [at, setAt] = useState(0);
  const [pointed, setPointed] = useState<number | null>(null);
  const [crossedOut, setCrossedOut] = useState<string[]>([]);
  const [hint, setHint] = useState("");
  /** The right answer, once it is given. */
  const [answer, setAnswer] = useState("");
  const [isColoured, setColoured] = useState(false);
  /** The badge acts out its lesson: by itself after a right answer, and later when it is tapped. */
  const [isActing, setActing] = useState(false);
  const [isBusy, setBusy] = useState(false);
  const won = useRef<HTMLDivElement>(null);
  /** What a tapped word opened. */
  const [slip, setSlip] = useState<Slip | null>(null);
  /** The green pencil in *Colours*. It goes when someone rubs it off, or presses the button. */
  const [green, setGreen] = useState<"there" | "going" | "gone">("there");
  /** The person someone added to the crowd in *Big or small risk*, and where. */
  const [added, setAdded] = useState<readonly [number, number]>();
  const putBack = usePutBack(section);
  const underGreen = useRef<HTMLSpanElement>(null);

  // The buttons of the last step are gone, so the keyboard needs a new place.
  const lastStep = useRef(step);
  useEffect(() => {
    if (lastStep.current === step) return;
    lastStep.current = step;
    setActing(false);
    scrollTo(0, 0);
    words.current?.focus({ preventScroll: true });
  }, [step]);

  // Turning a page or taking another step puts the slip away.
  useEffect(() => setSlip(null), [step, at]);

  // On a phone the words are longer than the window, so bring the ones that matter into view:
  // the last sentence of this stop, or the hint after a wrong answer.
  const lastPlace = useRef("");
  useEffect(() => {
    const place = `${at} ${hint}`;
    if (lastPlace.current && lastPlace.current !== place) {
      const parts = words.current?.querySelectorAll('[data-now="true"], [role="status"]');
      const behavior = prefersStillness() ? "auto" : "smooth";
      parts?.[parts.length - 1]?.scrollIntoView({ block: "nearest", behavior });
    }
    lastPlace.current = place;
  }, [at, hint]);

  // First the stamp comes down, and then the badge begins.
  useEffect(() => {
    if (!isColoured) return;
    const wait = setTimeout(() => setActing(true), prefersStillness() ? 0 : 900);
    return () => clearTimeout(wait);
  }, [isColoured]);

  const day = stickers[id];
  // The next page in the chapter that is still in pencil. After the last one it starts over.
  const place = chapter.sections.findIndex((section) => section.id === id);
  const others = [...chapter.sections.slice(place + 1), ...chapter.sections.slice(0, place)];
  const next = others.find((section) => !stickers[section.id]);

  async function choose(choice: string) {
    if (isBusy) return;
    setBusy(true);
    try {
      const reply = await answerQuestion({ badge: id, choice });
      if (reply.right) {
        setAnswer(choice);
        setHint("");
        setStep("right");
        keep(id);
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

  const hasSticker = day !== undefined;
  const isFinished = hasSticker && step === "read";
  const hasGreen = section?.rubOff !== undefined && !isFinished && green !== "gone";
  const stops = section ? stopsOf(section.text, section.mats, section.crowd) : [];
  const stop = isFinished ? { first: 0, last: Infinity } : stops[at];

  // The second step has another name where there is nothing to put back.
  const secondStep = section?.tryIt ? "Try it" : "Put it back";
  const isPractised = section?.tryIt ? added !== undefined : putBack.isDone;
  const practise = () => {
    putBack.startOver();
    setAdded(undefined);
    setStep("practise");
  };

  // On a computer it stands beside the step, on a phone beside the buttons.
  const all = putBack.things.length;
  const count =
    step === "read"
      ? `${at + 1} of ${stops.length}`
      : step === "practise" && all > 0
        ? `${all - putBack.waiting.length} of ${all}`
        : "";

  const onward = (
    <Link className={styles.main} to={next ? addressOfSection(next.id) : addressOfChapter(chapter.number)}>
      {next ? "Next page" : "Back to the chapter"}
    </Link>
  );

  return (
    <main className={styles.book} data-step={step} data-acting={isActing}>
      <Paper isCalm={isFinished} isButter={step === "right"} />
      <div className={styles.head} data-opening="false">
        <Link className={styles.chapter} to={addressOfChapter(chapter.number)}>
          {chapter.name}
        </Link>
        <h1 ref={heading} tabIndex={-1}>
          {name}
        </h1>
        <p className={styles.summary}>{step === "read" && section?.summary}</p>
      </div>

      <Contents chapter={chapter} open={id} />

      {step !== "right" &&
        (day ? (
          <button
            type="button"
            className={styles.corner}
            aria-label={`Watch ${name}`}
            onClick={() => setActing(true)}
          >
            <img src={drawingOf(id, "colour")} alt="" />
            <DateStamp date={dateOf(day)} />
          </button>
        ) : (
          <button
            type="button"
            className={styles.corner}
            aria-label="Go to the question"
            onClick={() => setStep("question")}
          >
            <img src={drawingOf(id, "outline")} alt="" />
          </button>
        ))}

      {hasFailed && <Failed tryAgain={tryAgain} />}

      {section && stop && (
        <>
          <div className={styles.stage}>
            {step === "read" && !isActing && !section.crowd && (
              <Mats
                mats={section.mats}
                standing={standingAt(section, stop, hasGreen ? section.rubOff : undefined)}
                pointed={pointed}
                onPoint={setPointed}
              />
            )}
            {step === "practise" &&
              (section.crowd ? (
                <Crowd
                  count={added ? 3 : 2}
                  words={section.crowd[added ? 1 : 0]?.word ?? ""}
                  added={added}
                  onAdd={added ? undefined : setAdded}
                />
              ) : (
                <EmptyMats section={section} state={putBack} />
              ))}
            {step === "read" && !isActing && section.crowd && (
              <Crowd {...crowdAt(section.text, section.crowd, stop)} />
            )}
            {step === "question" && (
              <Choices section={section} crossedOut={crossedOut} onChoose={choose} />
            )}
            {step === "right" && (
              <div ref={won} className={styles.won} data-acting={isActing}>
                <Badge
                  id={id}
                  name={name}
                  coloured={isColoured ? "already" : "now"}
                  date={dateOf(day!)}
                  onColoured={() => setColoured(true)}
                />
              </div>
            )}
            {isActing && (
              <ActingBadge
                id={id}
                name={name}
                round={won.current?.offsetHeight ?? 0}
                onClose={() => setActing(false)}
              />
            )}
          </div>

          <div ref={words} className={styles.said} tabIndex={-1}>
            {step === "read" && (
              <>
                <p className={styles.text} data-pointed={pointed !== null}>
                  {section.text.map((sentence, index) => (
                    <Fragment key={index}>
                      <span
                        ref={index === section.rubOff ? underGreen : undefined}
                        data-now={isFinished || (index >= stop.first && index <= stop.last)}
                        data-pointed={index === pointed && index <= stop.last}
                        onPointerEnter={(event) =>
                          event.pointerType === "mouse" && setPointed(index)
                        }
                        onPointerLeave={() => setPointed(null)}
                      >
                        <Sentence sentence={sentence} words={section.words} onOpen={setSlip} />
                      </span>{" "}
                    </Fragment>
                  ))}
                  {hasGreen && (
                    <Green
                      sentence={underGreen}
                      isGoing={green === "going"}
                      onGone={() => setGreen("gone")}
                    />
                  )}
                </p>
                <div className={styles.more}>
                  {section.card && (
                    <button
                      type="button"
                      className={styles.quiet}
                      onClick={() => setSlip(section.card!)}
                    >
                      {section.card.title}
                    </button>
                  )}
                  <details className={styles.sources}>
                    <summary>Sources</summary>
                    <Links sources={section.sources} />
                  </details>
                </div>
              </>
            )}
            {step === "practise" &&
              (section.tryIt ? (
                <>
                  <p className={styles.task}>{added ? section.tryIt.right : section.tryIt.text}</p>
                  <p className={styles.how} role="status">
                    {!added
                      ? section.tryIt.how
                      : !hasSticker && "One question colours this page in."}
                  </p>
                </>
              ) : (
                <Tray
                  state={putBack}
                  isAboutOrder={isAboutOrder(section.mats)}
                  isFinished={hasSticker}
                />
              ))}
            {(step === "question" || step === "right") && (
              <Question text={section.question} answer={answer} />
            )}
            {step === "question" && (
              <>
                <p className={styles.how}>Tap the answer, or drag it into the line.</p>
                <p className={styles.hint} role="status">
                  {hint}
                </p>
              </>
            )}
          </div>

          <div className={styles.side}>
            {step === "right" ? (
              <div className={styles.then} data-late="true">
                <p>
                  <strong>Coloured in.</strong> It stays in this browser. Sign-ups open later.
                </p>
                {onward}
                <button type="button" className={styles.quiet} onClick={() => setStep("read")}>
                  Back to the page
                </button>
              </div>
            ) : isFinished ? (
              <div className={styles.then}>
                {onward}
                <button type="button" className={styles.quiet} onClick={practise}>
                  {secondStep} again
                </button>
              </div>
            ) : (
              <>
                <ol className={styles.steps}>
                  <StepButton isOpen={step === "read"} count={count} onClick={() => setStep("read")}>
                    Read
                  </StepButton>
                  <StepButton isOpen={step === "practise"} count={count} onClick={practise}>
                    {secondStep}
                  </StepButton>
                  {!hasSticker && (
                    <StepButton isOpen={step === "question"} onClick={() => setStep("question")}>
                      One question
                    </StepButton>
                  )}
                </ol>
                <div className={styles.bar}>
                  {step === "read" ? (
                    <>
                      {hasGreen && (
                        <button
                          type="button"
                          className={styles.outlined}
                          onClick={() => setGreen("going")}
                        >
                          Rub off the green
                        </button>
                      )}
                      <button
                        type="button"
                        className={styles.main}
                        onClick={() => (at < stops.length - 1 ? setAt(at + 1) : practise())}
                      >
                        {at < stops.length - 1 ? "Next" : secondStep}
                      </button>
                      {at > 0 && (
                        <button type="button" className={styles.quiet} onClick={() => setAt(at - 1)}>
                          Back
                        </button>
                      )}
                      <span className={styles.count}>{count}</span>
                    </>
                  ) : step === "practise" ? (
                    <>
                      <button
                        type="button"
                        className={isPractised ? styles.main : styles.quiet}
                        onClick={() => setStep(hasSticker ? "read" : "question")}
                      >
                        {hasSticker
                          ? isPractised
                            ? "Done"
                            : "Stop here"
                          : isPractised
                            ? "One question"
                            : "Skip to the question"}
                      </button>
                      <span className={styles.count}>{count}</span>
                    </>
                  ) : (
                    <button
                      type="button"
                      className={styles.quiet}
                      onClick={() => {
                        setAt(0);
                        setStep("read");
                      }}
                    >
                      Read it again
                    </button>
                  )}
                </div>
              </>
            )}
          </div>
        </>
      )}
      {slip && (
        <PaperSlip
          slip={slip}
          names={new Map(chapters.flatMap(({ sections }) => sections.map(({ id, name }) => [id, name])))}
          open={id}
          onClose={() => setSlip(null)}
        />
      )}
    </main>
  );
}

interface StepButtonProps {
  isOpen: boolean;
  count?: string;
  onClick: () => void;
  children: ReactNode;
}

const StepButton = ({ isOpen, count, onClick, children }: StepButtonProps) => (
  <li>
    <button type="button" aria-current={isOpen ? "step" : undefined} onClick={onClick}>
      {children}
    </button>
    {isOpen && <span className={styles.count}>{count}</span>}
  </li>
);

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

/** The other pages of the chapter, as small badges. */
function Contents({ chapter, open }: { chapter: Chapter; open: string }) {
  const stickers = useStickers();
  return (
    <nav className={styles.contents} aria-label="Contents">
      <Link className={styles.quiet} to={addressOfChapter(chapter.number)}>
        Contents
      </Link>
      {chapter.sections.map(({ id, name }) => (
        <Link
          key={id}
          to={addressOfSection(id)}
          title={name}
          aria-label={name}
          aria-current={id === open ? "page" : undefined}
        >
          <img src={drawingOf(id, stickers[id] ? "colour" : "outline")} alt="" />
        </Link>
      ))}
    </nav>
  );
}
