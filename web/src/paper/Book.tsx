import { useQuery } from "@tanstack/react-query";
import { Navigate } from "react-router";
import { readWholeBook, type Chapter, type Food, type Section } from "../almanac/book";
import { inFull, type Challenge } from "../almanac/challenges";
import { drawingOfStamp } from "../almanac/ink";
import { Print } from "../almanac/Print";
import { dateOf, useBadges, useStickers } from "../almanac/stickers";
import { isFinished } from "../almanac/together";
import { Links } from "../almanac/Words";
import { get, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { DateStamp } from "../badges/Badge";
import { drawingOf } from "../badges/drawings";
import { Sheet, Waiting } from "./Paper";
import styles from "./Book.module.css";

async function read(isMember: boolean) {
  const book = await readWholeBook();
  const notes = new Map<string, string>();
  // Without an account there are no margins and no big stamps.
  if (!isMember) return { ...book, notes, challenges: [] };
  for (const { sections } of book.chapters) {
    const margins = await Promise.all(sections.map(({ id }) => get<Schemas["Margin"]>(`/api/margins/${id}`)));
    margins.forEach(({ note }, index) => note && notes.set(sections[index]!.id, note));
  }
  const challenges = await get<Challenge[]>("/api/challenges");
  // So the stamps are on the page before it prints.
  await Promise.all(challenges.map(({ chapter, stamp }) => stamp && drawingOfStamp(chapter).catch(() => {})));
  return { ...book, notes, challenges };
}

/** The finished Food Almanac as a small book: every page with its date, and what they wrote in its margin. */
export function Book() {
  const { data: session, isFetched } = useSession();
  const badges = useBadges();
  const stickers = useStickers();
  const { data: book, error } = useQuery({
    queryKey: ["paper", "almanac"],
    queryFn: () => read(session?.who === "member"),
    enabled: isFetched,
    gcTime: 0,
  });

  if (!book || badges.isPending || badges.isError)
    return <Waiting hasFailed={badges.isError || error !== null}>Opening the book…</Waiting>;
  const { chapters, sections, notes, challenges } = book;
  if (!isFinished(chapters, stickers)) return <Navigate to="/almanac/cover" replace />;

  const days = [...sections.keys()].map((id) => stickers[id]!).toSorted();
  const [first, last] = [inFull(days[0]!), inFull(days.at(-1)!)];
  const foods = book.foods.filter(({ id }) => id in stickers);
  return (
    <Sheet name="Food Almanac" back="/almanac/cover" isBook>
      <p>
        All {sections.size} pages coloured in, {first === last ? `on ${first}` : `from ${first} to ${last}`}.
      </p>
      <p className={styles.small}>General knowledge, not medical advice. A dietitian hasn’t reviewed it yet.</p>
      <div className={styles.stickers}>
        {Object.keys(stickers).map((id) => {
          const drawing = drawingOf(id, "colour");
          return drawing && <img key={id} src={drawing} alt="" />;
        })}
      </div>
      {chapters.map((chapter) => (
        <section key={chapter.number} className={styles.chapter}>
          <Opening chapter={chapter} stamp={challenges.find((one) => one.chapter === chapter.number)?.stamp} />
          {chapter.sections.map(({ id }, index) => (
            <Page
              key={id}
              section={sections.get(id)!}
              number={`${chapter.number + 1}.${index + 1}`}
              day={stickers[id]!}
              note={notes.get(id)}
              // In a hard time nothing asks them a question.
              isStopped={badges.data.stopped === true}
            />
          ))}
          <p className={styles.closing}>{chapter.closing.join(" ")}</p>
        </section>
      ))}
      {foods.length > 0 && <Back foods={foods} />}
    </Sheet>
  );
}

function Opening({ chapter, stamp }: { chapter: Chapter; stamp?: Schemas["ChapterStamp"] }) {
  return (
    <div className={styles.opening}>
      <div>
        <h2>
          <span>{chapter.number + 1}</span> {chapter.name}
        </h2>
        <p>{chapter.opening.join(" ")}</p>
      </div>
      {stamp && (
        <div className={styles.stamp}>
          <Print chapter={chapter} press={stamp} isSmall />
          <p className={styles.small}>Stamped {inFull(stamp.date)}</p>
        </div>
      )}
    </div>
  );
}

interface PageProps {
  section: Section;
  /** Such as "1.2". */
  number: string;
  day: string;
  note?: string;
  isStopped: boolean;
}

/** The lesson, and in the margin its badge with their words. */
const Page = ({ section, number, day, note, isStopped }: PageProps) => (
  <section className={styles.page}>
    <div>
      <h3>
        <span>{number}</span> {section.name}
      </h3>
      <p className={styles.summary}>{section.summary}</p>
      <p>{section.text.join(" ")}</p>
      <p className={styles.small}>
        Sources: <Links sources={section.sources} />
      </p>
    </div>
    <div>
      <div className={styles.badge}>
        <img src={drawingOf(section.id, "colour")} alt="" />
        <DateStamp date={dateOf(day)} />
      </div>
      {note && section.margin && !isStopped && <p className={styles.nudge}>{section.margin}</p>}
      {note && <p className={styles.note}>{note}</p>}
    </div>
  </section>
);

/** The foods they wrote, in rows of two. Safari can't print columns, and cuts one in half. */
const Back = ({ foods }: { foods: Food[] }) => (
  <section className={styles.chapter}>
    <h2>Foods, A to Z</h2>
    {foods.map((_, index) => index % 2 === 0 && (
      <div key={index} className={styles.foods}>
        {foods.slice(index, index + 2).map(({ id, name, fact, source }) => (
          <div key={id} className={styles.food}>
            <img src={drawingOf(id, "colour")} alt="" />
            <div>
              <h3>{name}</h3>
              <p>{fact}</p>
              {source && (
                <p className={styles.small}>
                  Source: <Links sources={[source]} />
                </p>
              )}
            </div>
          </div>
        ))}
      </div>
    ))}
  </section>
);
