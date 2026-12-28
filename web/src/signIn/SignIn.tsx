import { useQuery } from "@tanstack/react-query";
import { Link, Navigate, useLocation } from "react-router";
import { useBadges } from "../almanac/stickers";
import { get, type Schemas } from "../api/server";
import { useSession } from "../api/session";
import { useHeading } from "../frame/heading";
import { usePageLight } from "../frame/PageLight";
import { PlainPage } from "../frame/PlainPage";
import { Top } from "../frame/Top";
import { pictureOf } from "../pictures";
import { BadgeRow } from "../today/BadgePicture";
import {
  badgesIn, count, type Day, dayAndMonth, inNumbers, inWords, isHard, withoutBadges,
} from "../today/days";
import { Foods } from "../today/Foods";
import { Sentence, sizeFor } from "../today/Sentence";
import book from "../today/Today.module.css";
import { Cover } from "./Cover";
import { useFromGoogle } from "./fromGoogle";
import styles from "./SignIn.module.css";
import { rememberedPage, rememberPage } from "./wayBack";

const privacyPages = (
  <>
    <Link to="/privacy">Privacy policy</Link> <Link to="/health-data">Your health data</Link>
  </>
);

/** Signing in with Google, while that is open. */
export function SignIn() {
  const { ending } = useFromGoogle();
  const { data: session, isFetched } = useSession();
  const { data: days = [], isLoading } = useQuery({
    queryKey: ["days"],
    queryFn: () => get<Day[]>("/api/days"),
    enabled: session?.who === "trial",
  });
  const { data: badges, isFetched: areCounted } = useBadges();
  if (!isFetched || isLoading || !areCounted) return null;
  if (session?.who === "member") return <Navigate to="/today" replace />;
  if (session?.canSignIn) return <OpenBook {...session} days={days} kept={badges} ending={ending} />;
  return (
    <PlainPage name="Sign in">
      <p>
        {session
          ? "Sign-ups open later."
          : "Your diary isn’t opening right now. Nothing is lost. Reload the page in a moment."}
      </p>
      <p className={styles.links}>{privacyPages}</p>
    </PlainPage>
  );
}

interface Props extends Pick<Schemas["Session"], "who"> {
  days: Day[];
  kept?: Schemas["Badges"];
  ending: string | null;
}

/** On the left what they wrote, or the cover of the diary. On the right the way in. */
function OpenBook({ who, days, kept, ending }: Props) {
  const heading = useHeading("Sign in");
  usePageLight();
  const hasSeat = who === "guest" || who === "trial";
  const isDown = ending === "down";
  const from = (useLocation().state as { from?: string } | null)?.from ?? (ending ? rememberedPage() : undefined);
  const written = inNumbers(days);
  // Whoever only read the book so far. Whoever isn't a guest can't make an account to keep them.
  const stickers = hasSeat && !written ? (kept?.coloured.map(({ id }) => id) ?? []) : [];
  const theirs = written || count(stickers.length, "sticker", "stickers");
  const latest = days.find(({ entries }) => entries.length > 0);
  // When something is hard, the paper lies flat here too.
  const isFlat = isHard(days);
  const badges = badgesIn(days);

  return (
    <div className={book.desk} data-flat={isFlat}>
      <Top />
      <main>
        <div className={`${book.book} ${latest ? styles.halves : styles.closed}`}>
          {latest ? <LatestDay {...latest} isFlat={isFlat} /> : <Cover stickers={stickers} />}
          <section className={book.right} aria-label="Sign in">
            <div className={`${book.wall} ${styles.wall}`}>
              <h1 ref={heading} tabIndex={-1}>
                {theirs ? `Keep your ${theirs}` : "Open your diary"}
              </h1>
              {badges.length > 0 ? <BadgeRow badges={badges} /> : !isFlat && <Card />}
            </div>
            <div className={styles.below}>
              {ending === "cancelled" && (
                <p className={styles.ending} role="status">
                  You’re not signed in yet.
                </p>
              )}
              {isDown && (
                <p className={styles.ending} role="status">
                  Google isn’t answering, so you can’t sign in right now.{" "}
                  {theirs &&
                    kept?.keptUntil &&
                    `${written ? "What you wrote stays" : "Your stickers stay"} here until ${dayAndMonth(kept.keptUntil)}. `}
                  Try again in a few minutes.
                </p>
              )}
              {/* The server sends them on to Google, so this isn't a page of ours. */}
              <a className={styles.google} href="/auth/google" onClick={() => rememberPage(from)}>
                {isDown ? "Try Google again" : "Continue with Google"}
              </a>

              <div className={styles.notes}>
                <section>
                  <h2>Who can see what you write</h2>
                  <p>
                    Our server at DigitalOcean stores it, Cloudflare carries it there, and Anthropic’s Claude sorts
                    it and sums up your week. If you connect our bot, Telegram carries what you and it write there. We
                    don’t sell any of it, show ads next to it or train models on it.
                  </p>
                </section>
                <section>
                  <h2>What we ask Google for</h2>
                  <p>
                    Your email address and account ID, nothing else.{" "}
                    {hasSeat ? "If you’re new, this makes your account." : "No account yet? Sign-ups open later."}
                  </p>
                </section>
              </div>
              <p className={styles.links}>
                {privacyPages} <Link to={from ?? (who === "trial" ? "/today" : "/")}>Not now, go back</Link>
              </p>
            </div>
          </section>
        </div>
      </main>
    </div>
  );
}

/** The last day with an entry, as Today shows it, but only to look at. */
const LatestDay = ({ date, entries, isFlat }: Day & { isFlat: boolean }) => (
  <section className={book.left} aria-label="What you wrote">
    <div className={book.stage}>
      <p className={book.day}>{inWords(date, { weekday: "long" })}</p>
      <p className={book.date}>{inWords(date, { dateStyle: "long" })}</p>
      {!isFlat && <Foods entries={entries} />}
    </div>
    <div className={book.entries} style={sizeFor(entries)}>
      {entries.map((entry) => (
        <Sentence key={entry.id} entry={isFlat ? withoutBadges(entry) : entry} />
      ))}
    </div>
  </section>
);

/** The diary isn't anybody's yet. */
const Card = () => (
  <div className={styles.card} aria-hidden="true">
    This diary belongs to
    <img src={pictureOf("noodles")} alt="" />
  </div>
);
