import { useEffect, useRef, useState, type CSSProperties } from "react";
import { Link, Navigate, useNavigate } from "react-router";
import { patch, post, type Schemas } from "../api/server";
import { useHeading } from "../frame/heading";
import { pictureOf, widthOf } from "../pictures";
import { glide } from "../stillness";
import styles from "./Almanac.module.css";
import { addressOfChapter, addressOfSection, type Chapter } from "./book";
import own from "./Challenge.module.css";
import {
  addressOfChallenge,
  inFull,
  isEnough,
  useChallenge,
  useKeepChallenge,
  useStartChallenge,
  type Challenge,
} from "./challenges";
import type { Press } from "./ink";
import { Failed, Paper } from "./Paper";
import { Print } from "./Print";
import { StampTool } from "./StampTool";

const NOT_ANSWERING = "The server isn’t answering. Try again in a moment.";
const COUNTS = ["None", "One", "Two", "Three", "Four", "Five"];

/**
 * The challenge of a chapter, or the stamp that waits because they left before pressing it. Only for
 * someone who is signed in. Everyone else finds the opening of the chapter here.
 */
export function ChallengePage({ chapter, isWaiting }: { chapter: Chapter; isWaiting: boolean }) {
  const { challenge, isPending, hasFailed, tryAgain } = useChallenge(chapter.number);
  if (challenge && isWaiting && challenge.earnedWith) {
    return <Result chapter={chapter} challenge={challenge} right={challenge.earnedWith} />;
  }
  if (challenge && !isWaiting && (challenge.question || challenge.right.length > 0)) {
    return <Asking chapter={chapter} challenge={challenge} />;
  }
  return (
    <main className={styles.book} aria-busy={isPending}>
      <Paper />
      {hasFailed && <Failed tryAgain={tryAgain} />}
      {!isPending && !hasFailed && <Navigate to={addressOfChapter(chapter.number)} replace />}
    </main>
  );
}

interface Props {
  chapter: Chapter;
  challenge: Challenge;
}

/** The question they just answered. It stays until they go on. */
interface Answered {
  question: Schemas["ChallengeQuestion"];
  choice: string;
  /** Missing while the server decides. */
  reply?: Schemas["ChallengeReply"];
}

function Asking({ chapter, challenge }: Props) {
  const [answered, setAnswered] = useState<Answered>();
  const [hasFailed, setFailed] = useState(false);
  const keep = useKeepChallenge();
  const heading = useHeading(`Chapter challenge, ${chapter.name}`);
  const words = useRef<HTMLParagraphElement>(null);
  const after = useRef<HTMLDivElement>(null);

  const reply = answered?.reply;
  const question = answered?.question ?? challenge.question;
  const number = challenge.right.length + (reply ? 0 : 1);
  const isLast = reply !== undefined && !challenge.question;

  // On a phone it is further down than the choices.
  useEffect(() => {
    if (reply) after.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [reply]);

  if (!question) return <Result chapter={chapter} challenge={challenge} right={challenge.right} />;

  async function choose(choice: string) {
    if (answered) return;
    setAnswered({ question: question!, choice });
    setFailed(false);
    try {
      const reply = await post<Schemas["ChallengeReply"]>(
        `/api/challenges/${chapter.number}/answers`,
        { question: question!.id, choice } satisfies Schemas["ChallengeAnswer"],
        AbortSignal.timeout(15_000),
      );
      await keep(reply.challenge);
      setAnswered({ question: question!, choice, reply });
    } catch {
      setAnswered(undefined);
      setFailed(true);
    }
  }

  /** The button they pressed is gone then, so the keyboard needs a new place. */
  function goOn() {
    setAnswered(undefined);
    words.current?.focus({ preventScroll: true });
    heading.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }

  const section = chapter.sections.find(({ id }) => id === reply?.section);
  return (
    <main className={`${styles.book} ${own.asking}`}>
      <Paper />
      <div className={styles.head} data-opening="true">
        <WayBack chapter={chapter} />
        <h1 ref={heading} tabIndex={-1}>
          Chapter challenge
        </h1>
        <p className={styles.summary}>Question {number} of 5</p>
      </div>

      <Standing key={question.id} foods={question.foods} />

      <div className={styles.said}>
        <p ref={words} className={own.question} tabIndex={-1}>
          {question.text}
        </p>
        <div className={own.choices}>
          {question.choices.map((choice) => (
            <button
              key={choice}
              type="button"
              aria-disabled={answered !== undefined}
              data-chosen={choice === answered?.choice}
              data-right={reply && choice === reply.answer}
              onClick={() => choose(choice)}
            >
              {choice}
            </button>
          ))}
        </div>
      </div>

      <div className={`${styles.side} ${own.side}`}>
        <Dots right={challenge.right} />
        <div ref={after} className={own.after}>
          <div role="status">
            {hasFailed && <p>{NOT_ANSWERING}</p>}
            {reply?.right && <p>That’s it.</p>}
            {reply && !reply.right && (
              <p>
                <span className={own.unseen}>The answer is {reply.answer}. </span>
                It’s in this page of the Food Almanac:{" "}
                <Link to={addressOfSection(reply.section)}>{section?.name}</Link>.
              </p>
            )}
          </div>
          {reply && (
            <button type="button" className={styles.main} onClick={goOn}>
              {isLast ? "See how you did" : "Next question"}
            </button>
          )}
        </div>
      </div>
    </main>
  );
}

/** How a challenge came out. After four right, the whole page lies flat, and they press the stamp. */
function Result({ chapter, challenge, right }: Props & { right: boolean[] }) {
  const hasPassed = isEnough(right);
  const { stamp } = challenge;
  const count = COUNTS[right.filter(Boolean).length];
  const keep = useKeepChallenge();
  const navigate = useNavigate();
  const { start, hasFailed } = useStartChallenge(chapter.number);

  /** They press it once more. Until then, the old one is still theirs. */
  const [isAgain, setAgain] = useState(false);
  /** It shows at once, before the server knows. */
  const [pressed, setPressed] = useState<Press>();
  const [note, setNote] = useState("");
  const print = useRef<HTMLSpanElement>(null);
  const shown = pressed ?? (isAgain ? undefined : stamp);

  const title = `${count} of five. ${
    !hasPassed ? "Not this time." : shown ? "This chapter has its stamp." : "Stamp your chapter."
  }`;
  const heading = useHeading(title);

  // The wooden stamp is gone, so the keyboard needs a new place.
  useEffect(() => {
    if (pressed) print.current?.focus({ preventScroll: true });
  }, [pressed]);

  // It took the place of a question.
  useEffect(() => {
    heading.current?.focus({ preventScroll: true });
    window.scrollTo(0, 0);
  }, [heading]);

  async function save(press: Press) {
    setPressed(press);
    setNote("");
    try {
      const { timeZone } = Intl.DateTimeFormat().resolvedOptions();
      const body: Schemas["StampPress"] = { ...press, timeZone };
      await keep(await patch(`/api/challenges/${chapter.number}`, body, AbortSignal.timeout(15_000)));
      setAgain(false);
    } catch {
      setNote("That one isn’t saved. Press it again in a moment.");
      setAgain(true);
    }
    // From here on it is the one the server has, or none.
    setPressed(undefined);
  }

  function pressAgain() {
    setAgain(true);
    setNote("");
  }

  async function takeAgain() {
    if (await start()) navigate(addressOfChallenge(chapter.number));
  }

  return (
    <main className={`${styles.book} ${own.result}`} data-passed={hasPassed}>
      <Paper isFlat={hasPassed} />
      <div className={styles.head} data-opening="true">
        <WayBack chapter={chapter} />
        <h1 ref={heading} tabIndex={-1}>
          {title}
        </h1>
      </div>

      <div className={styles.said}>
        <p className={own.text}>
          {hasPassed
            ? chapter.closing.join(" ")
            : "Nothing is lost, and every badge keeps its colour. Come back whenever you like."}
        </p>
      </div>

      <div className={own.stamping}>
        {!hasPassed ? (
          <Empty />
        ) : shown ? (
          <Print ref={print} chapter={chapter} press={shown} />
        ) : (
          <StampTool chapter={chapter} isAgain={isAgain} onPress={save} />
        )}
        {hasPassed && (
          <div className={own.under}>
            <p role="status">
              {note ||
                (pressed ? "" : shown ? `Stamped ${inFull(stamp!.date)}.` : "Press down, hold, and let go.")}
            </p>
            {shown && !pressed && (
              <button type="button" className={styles.quiet} onClick={pressAgain}>
                Stamp again
              </button>
            )}
          </div>
        )}
        <Dots right={right} />
      </div>

      <div className={own.ways}>
        <Link to={addressOfChapter(chapter.number)}>
          <strong>Back to the chapter</strong>
        </Link>
        <button type="button" className={styles.quiet} onClick={takeAgain}>
          Take it again
        </button>
        {hasFailed && <p role="alert">{NOT_ANSWERING}</p>}
      </div>
    </main>
  );
}

const WayBack = ({ chapter }: { chapter: Chapter }) => (
  <Link className={own.over} to={addressOfChapter(chapter.number)}>
    {chapter.name}
  </Link>
);

/** Where the foods of a question stand: how far across, how far in front of the wall, and how tall. */
const PLACES = [
  [[46, 26, 186]],
  [[33, 18, 170], [62, 30, 156]],
  [[24, 18, 160], [49, 30, 146], [73, 16, 152]],
  [[17, 18, 166], [40, 32, 128], [60, 14, 134], [80, 30, 132]],
] as const;

/** The foods of a question. The question names them, so nobody has them read out twice. */
function Standing({ foods }: { foods: string[] }) {
  const places = PLACES[foods.length - 1];
  return (
    <div className={own.stage} aria-hidden="true">
      {!places && <Empty />}
      {foods.map((food, index) => {
        const [across, front, size] = places![index]!;
        const ratio = widthOf(food);
        // A wide one is lower, or a loaf of bread would be huge.
        const height = Math.min(0.77, 0.86 / ratio) * size;
        const place = { "--across": across, "--front": front, "--height": height, "--i": index };
        return (
          <span key={food} style={place as CSSProperties}>
            <img src={pictureOf(food)} style={{ aspectRatio: ratio }} alt="" />
          </span>
        );
      })}
    </div>
  );
}

/** Where the big stamp goes. */
const Empty = () => (
  <svg className={own.empty} viewBox="0 0 300 300" aria-hidden="true">
    <circle cx="150" cy="150" r="138" />
  </svg>
);

/** One for each question: filled when it was right, a circle when it was wrong, and dashed until then. */
function Dots({ right }: { right: boolean[] }) {
  const count = right.filter(Boolean).length;
  return (
    <div className={own.dots} role="img" aria-label={`${count} right so far, of ${right.length} answered`}>
      {[0, 1, 2, 3, 4].map((index) => (
        <span key={index} data-right={right[index]}>
          {right[index] && "✓"}
        </span>
      ))}
    </div>
  );
}
