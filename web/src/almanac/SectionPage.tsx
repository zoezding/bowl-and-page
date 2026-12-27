import { Fragment, useEffect, useRef, useState } from "react";
import { Link } from "react-router";
import { DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { useHeading } from "../frame/heading";
import { glide } from "../stillness";
import styles from "./Almanac.module.css";
import { BadgePage } from "./BadgePage";
import { addressOfChapter, addressOfSection, useSection, type Chapter } from "./book";
import { Crowd } from "./Crowd";
import { Green } from "./Green";
import { Failed, Paper } from "./Paper";
import { EmptyMats, Tray, usePutBack } from "./PutBack";
import { crowdAt, isAboutOrder } from "./reading";
import { makeRoom, Mats, standingIn } from "./Stage";
import { dateOf, useStickers } from "./stickers";
import { Links, PaperSlip, Sentence, type Slip } from "./Words";

interface Props {
  chapters: Chapter[];
  chapter: Chapter;
  id: string;
}

/** One section. The lesson is on the left page, and its badge with the question on the right. */
export function SectionPage({ chapters, chapter, id }: Props) {
  const name = chapter.sections.find((section) => section.id === id)!.name;
  const { page: section, hasFailed, tryAgain } = useSection(id);
  const stickers = useStickers();
  const heading = useHeading(name);
  const words = useRef<HTMLDivElement>(null);
  const badgePage = useRef<HTMLElement>(null);

  /** The foods are off their mats, and someone puts them back. */
  const [isPractising, setPractising] = useState(false);
  /** The sentence under the pointer. */
  const [pointed, setPointed] = useState<number | null>(null);
  /** What a tapped word opened. */
  const [slip, setSlip] = useState<Slip | null>(null);
  /** The green pencil in *Colours*. It goes when someone rubs it off, or presses the button. */
  const [green, setGreen] = useState<"there" | "going" | "gone">("there");
  /** The person someone added to the crowd in *Big or small risk*, and where. */
  const [added, setAdded] = useState<readonly [number, number]>();
  const putBack = usePutBack(section);
  const underGreen = useRef<HTMLSpanElement>(null);

  // It was coloured in before they came. Then the page is calmer, and has no green pencil.
  const [isFinished] = useState(stickers[id] !== undefined);
  const day = stickers[id];

  // The button they pressed is gone, so the keyboard needs a new place.
  const wasPractising = useRef(false);
  useEffect(() => {
    if (wasPractising.current === isPractising) return;
    wasPractising.current = isPractising;
    setSlip(null);
    setPointed(null);
    words.current?.focus({ preventScroll: true });
    // On a phone the mats are above the words, and it's the mats that change.
    heading.current?.scrollIntoView({ block: "nearest", behavior: glide() });
  }, [isPractising, heading]);

  // The next page in the chapter that is still in pencil. After the last one it starts over.
  const place = chapter.sections.findIndex((section) => section.id === id);
  const others = [...chapter.sections.slice(place + 1), ...chapter.sections.slice(0, place)];
  const next = others.find((section) => !stickers[section.id]);
  const onward = next
    ? { address: addressOfSection(next.id), words: "Next page" }
    : { address: addressOfChapter(chapter.number), words: "Back to the chapter" };

  const hasGreen = section?.rubOff !== undefined && !isFinished && green !== "gone";
  const toPractise = section?.tryIt
    ? "Try it yourself"
    : isAboutOrder(section?.mats ?? [])
      ? "Put them in order yourself"
      : "Put them back yourself";
  const isPractised = section?.tryIt ? added !== undefined : putBack.isDone;
  const practise = () => {
    putBack.startOver();
    setAdded(undefined);
    setPractising(true);
  };

  return (
    <main className={`${styles.book} ${styles.section}`} data-practising={isPractising}>
      <Paper isCalm={isFinished} />
      <div className={styles.head} data-opening="false">
        <Link className={styles.chapter} to={addressOfChapter(chapter.number)}>
          {chapter.name}
        </Link>
        <h1 ref={heading} tabIndex={-1}>
          {name}
        </h1>
        <p className={styles.summary}>{section?.summary}</p>
      </div>

      <Contents chapter={chapter} open={id} />

      {/* Only on a phone, where the page with the badge lies further down. */}
      <button
        type="button"
        className={styles.corner}
        aria-label={day ? "Go to its badge" : "Go to the question"}
        onClick={() => {
          badgePage.current?.focus({ preventScroll: true });
          badgePage.current?.scrollIntoView({ block: "start", behavior: glide() });
        }}
      >
        <img src={drawingOf(id, day ? "colour" : "outline")} alt="" />
        {day && <DateStamp date={dateOf(day)} />}
      </button>

      {hasFailed && <Failed tryAgain={tryAgain} />}

      {section && (
        <>
          <div ref={makeRoom} className={styles.stage}>
            {section.crowd ? (
              <Crowd
                shown={
                  isPractising || added
                    ? section.crowd[added ? 1 : 0]!
                    : crowdAt(section.text, section.crowd, pointed)
                }
                added={added}
                onAdd={isPractising && !added ? setAdded : undefined}
              />
            ) : isPractising ? (
              <EmptyMats section={section} state={putBack} />
            ) : (
              <Mats
                mats={section.mats}
                standing={standingIn(section, hasGreen ? section.rubOff : undefined)}
                pointed={pointed}
                onPoint={setPointed}
              />
            )}
          </div>

          <div ref={words} className={styles.said} tabIndex={-1}>
            {!isPractising ? (
              <p className={styles.text}>
                {section.text.map((sentence, index) => (
                  <Fragment key={index}>
                    <span
                      ref={index === section.rubOff ? underGreen : undefined}
                      data-pointed={index === pointed}
                      onPointerEnter={(event) => event.pointerType === "mouse" && setPointed(index)}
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
            ) : section.tryIt ? (
              <>
                <p className={styles.task}>{added ? section.tryIt.right : section.tryIt.text}</p>
                <p className={styles.how} role="status">
                  {!added && section.tryIt.how}
                </p>
              </>
            ) : (
              <Tray state={putBack} isAboutOrder={isAboutOrder(section.mats)} />
            )}

            <div className={styles.more}>
              {isPractising ? (
                <button
                  type="button"
                  className={isPractised ? styles.main : styles.quiet}
                  onClick={() => setPractising(false)}
                >
                  Back to the text
                </button>
              ) : (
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
                  <button type="button" className={styles.quiet} onClick={practise}>
                    <strong>{toPractise}</strong>
                  </button>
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
                </>
              )}
            </div>
          </div>

          <BadgePage section={section} onward={onward} page={badgePage} />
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

/** The other pages of the chapter, as small badges. */
function Contents({ chapter, open }: { chapter: Chapter; open: string }) {
  const stickers = useStickers();
  return (
    <nav className={styles.contents} aria-label="Contents">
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
