import type { ReactNode } from "react";
import { pictureOf } from "../pictures";
import type { FigureProps } from "./Figure";
import figure from "./Figure.module.css";

/** A made-up cup of noodles, its front and its label. Six places on it can be tapped. */
export function Package({ drawn, now, onAsk }: FigureProps) {
  const pack = drawn.package;
  if (!pack) return null;

  /** The text, with a button where something can be tapped. */
  const marked = (text: string): ReactNode => {
    const ask = drawn.asks.find(({ shows }) => shows && text.includes(shows));
    if (!ask?.shows) return text;
    const start = text.indexOf(ask.shows);
    return (
      <>
        {marked(text.slice(0, start))}
        <button
          type="button"
          className={figure.place}
          aria-pressed={ask === now}
          onClick={() => onAsk(ask.name)}
        >
          {ask.shows}
        </button>
        {marked(text.slice(start + ask.shows.length))}
      </>
    );
  };

  return (
    <div className={figure.package}>
      <div className={figure.cup}>
        <p className={figure.product}>{pack.name}</p>
        <p>{marked(pack.claim)}</p>
        <img src={pictureOf("noodles")} alt="" />
        <p className={figure.symbol}>
          <svg viewBox="0 0 20 20" aria-hidden="true">
            <circle cx="8" cy="8" r="5.5" />
            <path d="M12 12l6 6" />
          </svg>
          {marked(pack.symbol)}
        </p>
      </div>
      <div className={figure.label}>
        <p className={figure.labelTitle}>Nutrition Facts</p>
        <p>{marked(pack.serving)}</p>
        <table>
          <thead>
            <tr>
              <th scope="col">Amount</th>
              <th scope="col">% Daily Value*</th>
            </tr>
          </thead>
          <tbody>
            {pack.table.map((row) => (
              <tr key={row.name}>
                <th scope="row">
                  <b>{row.name}</b> {row.amount}
                </th>
                <td>{marked(row.percent)}</td>
              </tr>
            ))}
          </tbody>
        </table>
        <p className={figure.rule}>*{pack.rule}</p>
      </div>
      <div className={figure.label} data-list="true">
        <p>
          <b>Ingredients:</b> {marked(pack.ingredients)}
        </p>
        <p>{pack.allergens}</p>
      </div>
    </div>
  );
}
