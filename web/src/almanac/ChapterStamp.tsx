import { Link, useNavigate } from "react-router";
import styles from "./Almanac.module.css";
import type { Chapter } from "./book";
import own from "./Challenge.module.css";
import { addressOfChallenge, addressOfStamp, inFull, useChallenge, useStartChallenge } from "./challenges";
import { Print } from "./Print";
import { useBadges } from "./stickers";

/** Takes someone to the question that is up, or starts a new challenge. */
function useTakeChallenge(chapter: Chapter) {
  const { challenge } = useChallenge(chapter.number);
  const { start, hasFailed } = useStartChallenge(chapter.number);
  const navigate = useNavigate();
  return {
    hasFailed,
    take: async () => {
      if (challenge?.question || (await start())) navigate(addressOfChallenge(chapter.number));
    },
  };
}

const NotAnswering = () => <p role="alert">The server isn’t answering. Try again in a moment.</p>;

/** The way in, on the opening of a chapter. Once the stamp is there, `ChapterStamp` takes its place. */
export function WayIn({ chapter }: { chapter: Chapter }) {
  const { isOpen, challenge } = useChallenge(chapter.number);
  const { take, hasFailed } = useTakeChallenge(chapter);
  const isStopped = useBadges().data?.stopped;
  if (!isOpen || challenge?.stamp) return null;
  if (challenge?.earnedWith) {
    return (
      <div className={own.wayIn}>
        <p>
          <strong>You passed. The stamp is yours to press.</strong>
        </p>
        <Link className={styles.main} to={addressOfStamp(chapter.number)}>
          Stamp this chapter
        </Link>
      </div>
    );
  }
  // In a hard time nothing asks them a question.
  if (isStopped) return null;
  return (
    <div className={own.wayIn}>
      <p>Five questions, four right, and this chapter gets its big stamp.</p>
      <button type="button" className={styles.quiet} onClick={take}>
        Chapter challenge
      </button>
      {hasFailed && <NotAnswering />}
    </div>
  );
}

/** The big stamp of a chapter, once they pressed it. */
export function ChapterStamp({ chapter }: { chapter: Chapter }) {
  const { challenge } = useChallenge(chapter.number);
  const { take, hasFailed } = useTakeChallenge(chapter);
  const isStopped = useBadges().data?.stopped;
  if (!challenge?.stamp) return null;
  return (
    <section className={own.stamped} aria-label="The big stamp">
      <Print chapter={chapter} press={challenge.stamp} isSmall />
      <div>
        <p>Stamped {inFull(challenge.stamp.date)}.</p>
        {!isStopped && (
          <button type="button" className={styles.quiet} onClick={take}>
            Take the challenge again
          </button>
        )}
        {hasFailed && <NotAnswering />}
      </div>
    </section>
  );
}
