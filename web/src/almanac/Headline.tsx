import { useState, type ReactNode } from "react";
import type { FigureProps } from "./Figure";
import figure from "./Figure.module.css";

/** Every question makes some words drop out of a headline. After the last one it is written again. */
export function Headline({ drawn, now, onAsk }: FigureProps) {
  const [asked, setAsked] = useState<string[]>([]);
  const { headline, asks } = drawn;
  if (!headline) return null;
  const isDone = asks.every(({ name }) => asked.includes(name));

  /** The headline, with every word that can drop out in a span of its own. */
  const cut = (text: string): ReactNode => {
    const ask = asks.find(({ shows }) => shows && text.includes(shows));
    if (!ask?.shows) return text;
    const start = text.indexOf(ask.shows);
    return (
      <>
        {cut(text.slice(0, start))}
        <span className={figure.hole} data-out={asked.includes(ask.name)}>
          <span>{ask.shows}</span>
        </span>
        {cut(text.slice(start + ask.shows.length))}
      </>
    );
  };

  return (
    <>
      <div className={figure.news}>
        <div className={figure.clipping}>
          {isDone ? (
            <p key="after" className={figure.after}>
              {headline.after}
            </p>
          ) : (
            <p className={figure.headline}>{cut(headline.text)}</p>
          )}
        </div>
        <div className={figure.people}>
          {headline.groups.map(({ name, count, of }) => (
            <p key={name}>
              <span className={figure.dots} aria-hidden="true">
                {Array.from({ length: of }, (_, person) => (
                  <i key={person} data-on={person < count} />
                ))}
              </span>
              <b>
                {count} in {of}
              </b>{" "}
              {name}
            </p>
          ))}
        </div>
      </div>
      <div className={figure.asks} data-long="true" role="group" aria-label={drawn.title}>
        {asks.map(({ name }) => (
          <button
            key={name}
            type="button"
            aria-pressed={now?.name === name}
            onClick={() => {
              onAsk(name);
              if (!asked.includes(name)) setAsked([...asked, name]);
            }}
          >
            {name}
          </button>
        ))}
      </div>
      <p className={figure.spoken} role="status">
        {isDone && `The headline now says: ${headline.after}`}
      </p>
    </>
  );
}
