import { Fragment, type Ref, useEffect, useRef } from "react";
import { Link } from "react-router";
import { addressOfSection, useChapters } from "../almanac/book";
import { dateOf, useStickers } from "../almanac/stickers";
import { isFinished } from "../almanac/together";
import type { Schemas } from "../api/server";
import { Badge } from "../badges/Badge";
import { keepMarks } from "../frame/WithMark";
import { PRINT } from "../paper/Paper";
import { glide } from "../stillness";
import { BadgePicture } from "./BadgePicture";
import { BackToToday } from "./DayBadges";
import { moreToLearn } from "./days";
import { isAboutTheirWords, OwnQuestion, WithGap } from "./OwnQuestion";
import styles from "./Today.module.css";

/** How far a question has come. */
export interface Asked {
  crossedOut: string[];
  hint?: string;
  isSkipped?: boolean;
  /** Its badge is in colour already, and they want to answer once more. */
  isAgain?: boolean;
}

interface Props {
  entry?: Schemas["Entry"];
  asked?: Asked;
  /** On a second phone it can be that the first one has written all three. */
  canWrite: boolean;
  /** The badge is still on its way here. */
  isArriving: boolean;
  /** The pencil is at work. */
  isColouring: boolean;
  /** On a phone this page is below the sentence, so bring it into view when something happens on it. */
  follows: boolean;
  /** They came here by pressing the badge, and it's gone from where it was. */
  wasPressed: boolean;
  spot: Ref<HTMLDivElement>;
  onAnswer: (choice: string) => void;
  onSkip: () => void;
  /** Without anything, the question is as it was at first. */
  onAsk: (asked?: Asked) => void;
  onColoured: () => void;
  /** Only when the book is open at an earlier day. */
  onBack?: () => void;
}

/** The right page: what an entry brought. */
export function BadgePage({
  entry, asked, canWrite, isArriving, isColouring, follows, wasPressed, spot, onBack, ...events
}: Props) {
  const page = useRef<HTMLElement>(null);
  const { badge, newFood, hidden } = entry ?? {};
  const { isSkipped = false } = asked ?? {};
  const next = isSkipped ? undefined : entry?.next;
  const inColour = newFood ?? hidden;
  const picture = badge ?? inColour ?? next;
  const isAnswered = badge?.coloured !== undefined && !asked?.isAgain;
  // Then a phone has to show the sentence, and the question under it.
  const isLeft = badge !== undefined && isAboutTheirWords(badge.question) && !isAnswered && !isSkipped;

  useEffect(() => {
    if (follows && !isLeft) page.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [entry?.id, asked, isAnswered, isArriving, follows, isLeft]);

  return (
    <section ref={page} className={styles.right} aria-label="Badge">
      <div className={styles.wall}>
        <div ref={spot} className={styles.spot}>
          {picture && !isArriving ? (
            <Badge
              key={`${entry?.id} ${picture.id}`}
              id={picture.id}
              name={picture.name}
              coloured={picture !== inColour && !badge?.coloured ? "no" : isColouring ? "now" : "already"}
              date={badge?.coloured && dateOf(badge.coloured.date)}
              onColoured={events.onColoured}
            />
          ) : (
            !isArriving && entry?.state !== "sorted" && <div className={styles.ring} />
          )}
        </div>
      </div>
      <div className={styles.butter} data-on={isAnswered} data-slowly={isColouring} />
      <div className={styles.words} aria-live="polite">
        {isArriving ? null : badge ? (
          <Words key={entry?.id} badge={badge} {...{ asked, isAnswered, isColouring, wasPressed }} {...events} />
        ) : inColour ? (
          <>
            <h2>{inColour.name}</h2>
            <p className={styles.lesson}>{newFood ? `New food. ${newFood.fact}` : hidden!.why}</p>
          </>
        ) : (
          <NoBadge key={entry?.id} state={entry?.state} {...{ next, isSkipped, canWrite }} onSkip={events.onSkip} />
        )}
        {onBack && (
          <p className={styles.back}>
            <BackToToday onBack={onBack} />
          </p>
        )}
        {entry && badge && !isArriving && (newFood || entry.more) && (
          <div className={styles.newFood}>
            {newFood && <BadgePicture {...newFood} coloured />}
            <p>
              <strong>{moreToLearn(entry) || newFood?.name}</strong>
              {newFood && ` New food. ${newFood.fact}`}
            </p>
          </div>
        )}
      </div>
    </section>
  );
}

/** What they pressed can be gone after it. Then the keyboard goes on from the heading of this page. */
function useNewPlace(now: string) {
  const heading = useRef<HTMLHeadingElement>(null);
  const before = useRef(now);
  useEffect(() => {
    if (before.current !== now) heading.current?.focus({ preventScroll: true });
    before.current = now;
  }, [now]);
  return heading;
}

function NoBadge({ state, next, isSkipped, canWrite, onSkip }: {
  state?: Schemas["Entry"]["state"];
  next?: Schemas["NextPage"];
  isSkipped: boolean;
} & Pick<Props, "canWrite" | "onSkip">) {
  const heading = useNewPlace(`${isSkipped}`);
  if (!state) {
    return (
      <>
        <h2>Nothing here yet</h2>
        <p>
          {canWrite ? "Write a meal or a feeling, and see what it touches. Or read" : "You can read"} a page in the{" "}
          <Link to="/almanac">Food Almanac</Link>.
        </p>
      </>
    );
  }
  if (state === "waiting") {
    return (
      <>
        <h2>Saved</h2>
        <p>Still sorting it out. If it touches a badge, you’ll see it here.</p>
      </>
    );
  }
  if (next) {
    return (
      <>
        <h2>Nothing new in this one</h2>
        <p className={styles.next}>
          Next in the book: <strong>{next.name}.</strong> {next.summary}
        </p>
        <p className={styles.ways}>
          <Link className={styles.write} to={addressOfSection(next.id)}>
            Open that page
          </Link>
          <button type="button" className={styles.skip} onClick={onSkip}>
            Not now
          </button>
        </p>
      </>
    );
  }
  return (
    <>
      <h2 ref={heading} tabIndex={-1}>
        Saved
      </h2>
      <p>Nothing new from this one. It’s on your page.</p>
      <Finished />
    </>
  );
}

/** After the last page of the book there is no next one. */
function Finished() {
  const { page: chapters } = useChapters();
  const stickers = useStickers();
  if (!chapters || !isFinished(chapters, stickers)) return null;
  return (
    <p className={styles.next}>
      Every page of the Food Almanac is coloured in.{" "}
      <Link to="/paper/almanac" state={PRINT}>
        Save it as a small book
      </Link>
    </p>
  );
}

function Words({ badge, asked, isAnswered, isColouring, wasPressed, onAnswer, onSkip, onAsk }: {
  badge: Schemas["EntryBadge"];
  isAnswered: boolean;
} & Pick<Props, "asked" | "isColouring" | "wasPressed" | "onAnswer" | "onSkip" | "onAsk">) {
  const { crossedOut = [], hint, isSkipped = false } = asked ?? {};
  const name = useNewPlace(`${isAnswered} ${isSkipped}`);
  useEffect(() => {
    if (wasPressed) name.current?.focus({ preventScroll: true });
  }, []);

  const heading = (
    <h2 ref={name} tabIndex={-1}>
      {badge.name}
    </h2>
  );
  if (badge.coloured && isAnswered) {
    const { lesson, sources } = badge.coloured;
    return (
      <>
        {heading}
        <div className={isColouring ? styles.afterButter : undefined}>
          <p className={styles.lesson}>{lesson.join(" ")}</p>
          <p className={styles.ways}>
            <Link to={addressOfSection(badge.id)}>Read the page</Link>
            <button type="button" onClick={() => onAsk({ crossedOut: [], isAgain: true })}>
              Answer again
            </button>
          </p>
          <p className={styles.sources}>
            {sources.length === 1 ? "Source: " : "Sources: "}
            {sources.map((source, index) => (
              <Fragment key={source.url}>
                {index > 0 && ", "}
                <a href={source.url} target="_blank" rel="noreferrer">
                  {source.name}
                </a>
              </Fragment>
            ))}
          </p>
        </div>
      </>
    );
  }
  if (isSkipped) {
    return (
      <>
        {heading}
        <p>Still in pencil. Answer it whenever you like.</p>
        <p className={styles.ways}>
          <button type="button" onClick={() => onAsk({ crossedOut, hint })}>
            Answer it now
          </button>
        </p>
      </>
    );
  }

  const { question } = badge;
  if (isAboutTheirWords(question)) {
    return (
      <>
        {heading}
        <p>{badge.summary}</p>
        <div className={styles.beside}>
          <OwnQuestion question={question} hint={hint} onSkip={onSkip} />
        </div>
      </>
    );
  }

  return (
    <>
      {heading}
      <p>{badge.summary}</p>
      <p className={styles.question}>
        <WithGap text={question.text} />
      </p>
      <p className={styles.choices}>
        {keepMarks(
          question.choices.flatMap(({ word }, index) => [
            index === 0 ? "" : index === question.choices.length - 1 ? " or " : ", ",
            crossedOut.includes(word) ? (
              <s key={word}>{word}</s>
            ) : (
              <button key={word} type="button" onClick={() => onAnswer(word)}>
                {word}
              </button>
            ),
          ]),
        )}
      </p>
      {hint && <p className={styles.hint}>{hint}</p>}
      <p className={styles.ways}>
        <button type="button" className={styles.skip} onClick={onSkip}>
          Skip this one
        </button>
      </p>
    </>
  );
}
