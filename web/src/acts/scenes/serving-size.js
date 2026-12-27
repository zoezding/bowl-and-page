// Serving size. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const lv = stage.spring(100, 90, 14);
  let end = false;
  const word = () => {
    const q = Math.round(lv.to);
    if (Math.abs(q - 175) <= 4 && !end) {
      end = true;
      lv.to = 175;
      stage.later(
        () => {
          stage.sparks(200, 128, 40, 12);
          stage.done(spoken[2]);
        },
        stage.isStill() ? 0 : 500,
      );
    } else if (!end) stage.say(spoken[1]);
  };
  const pot = (x, g0, per, sugar, name) => {
    const g = stage.pen,
      y0 = 58,
      y1 = 196,
      f = g0 / 230,
      w = 56,
      side = (y) => w - (13 * (y - y0)) / (y1 - y0),
      top = stage.mix(y1, y0, f);
    stage.shadow(x, 202, 48);
    stage.crayon(
      (p) => {
        p.moveTo(x - w, y0);
        p.lineTo(x + w, y0);
        p.lineTo(x + w - 13, y1);
        p.lineTo(x - w + 13, y1);
        p.closePath();
      },
      "#e9eef2",
      [x - w, y0, x + w, y1],
      { line: 0 },
    );
    stage.crayon(
      (p) => {
        p.moveTo(x - side(top), top);
        p.quadraticCurveTo(x - 20, top - 7, x, top);
        p.quadraticCurveTo(x + 22, top + 6, x + side(top), top);
        p.lineTo(x + side(y1), y1);
        p.lineTo(x - side(y1), y1);
        p.closePath();
      },
      "#f7e3e0",
      [x - w, top - 8, x + w, y1],
      { line: 2.6, gap: 8 },
    );
    g.strokeStyle = stage.INK;
    g.lineWidth = 3.8;
    g.lineJoin = "round";
    g.beginPath();
    g.moveTo(x - w, y0);
    g.lineTo(x - w + 13, y1);
    g.lineTo(x + w - 13, y1);
    g.lineTo(x + w, y0);
    g.stroke();
    stage.text(name, x, 36, 17);
    g.save();
    g.translate(x, 238);
    g.fillStyle = "#fffdf8";
    g.lineWidth = 2.4;
    g.beginPath();
    g.rect(-70, -28, 140, 56);
    g.fill();
    g.stroke();
    g.restore();
    stage.text(fill(written[2], { grams: per }), x, 224, 16);
    stage.line([x - 62, 236, x + 62, 236], 3);
    stage.text(fill(written[3], { sugars: sugar }), x, 252, 16);
    return top;
  };
  return {
    hot: (x) => x > 214,
    down: () => true,
    move(x, y, dx, dy) {
      if (end) return;
      lv.to = stage.clamp(lv.to - dy * 1.7, 40, 225);
      word();
    },
    next() {
      if (end) return 1400;
      lv.to = stage.mix(lv.to, 175, 0.5);
      if (Math.abs(lv.to - 175) < 40) lv.to = 175;
      word();
      return 900;
    },
    draw() {
      const a = pot(104, 175, 175, 9, written[0]),
        q = Math.round(lv.x),
        b = pot(296, lv.x, q, Math.round(q * 0.06), written[1]);
      stage.line([164, a, 236, a], 2.4, stage.INK, [6, 7]);
      if (!end) {
        stage.disc(366, b, 13, "#f0c64a");
        stage.line([366, b - 7, 366, b + 7], 2.4);
        stage.line([361, b - 3, 366, b - 8, 371, b - 3], 2.4);
        stage.line([361, b + 3, 366, b + 8, 371, b + 3], 2.4);
      }
    },
  };
};
