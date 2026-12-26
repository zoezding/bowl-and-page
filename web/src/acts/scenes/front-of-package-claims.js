// Front-of-package claims. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const horn = stage.part([
      54.6, 59, 92, 30, 97, 29, 104, 36, 108, 58, 103, 82, 98, 88, 92, 85, 78, 80, 79.4, 92, 68, 92,
      67, 74, 54.6, 68,
    ]),
    front = stage.part([12, 38, 49.6, 40, 49.6, 104, 12, 103]),
    spin = stage.spring(0, 40, 10),
    boom = stage.spring(0, 160, 8);
  let loud = 0,
    hand = null,
    met = 0;
  const words = ["Multigrain!", "100% whole wheat!", "No added sugar!"],
    say = [spoken[1], spoken[2], spoken[3]];
  const shout = () => {
    boom.v += 6;
    stage.say(say[loud % 3]);
    loud++;
  };
  const flip = () => {
    if (spin.to > 0.5 && !met) {
      met = 1;
      stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 900);
    }
  };
  return {
    side: true,
    hot: (x) => true,
    down(x, y) {
      hand = x < 170 ? { x, v: spin.to, m: 0 } : { horn: 1 };
      return true;
    },
    move(x) {
      if (hand && !hand.horn)
        spin.to = stage.clamp(hand.v + ((x - hand.x) / 120) * (hand.v > 0.5 ? 1 : 1), 0, 1);
    },
    up(z, m) {
      if (hand.horn) {
        if (m < 12) shout();
      } else {
        spin.to = m < 6 ? 1 - Math.round(hand.v) : Math.round(spin.to);
        flip();
      }
      hand = null;
    },
    next() {
      if (loud < 2) {
        shout();
        return 2000;
      }
      spin.to = 1;
      flip();
      return 1800;
    },
    draw() {
      const g = stage.pen,
        a = spin.x * Math.PI,
        c = Math.cos(a);
      stage.shadow(100, 254, 58);
      g.save();
      g.translate(100, 160);
      const big = 1 + spin.x * 0.2;
      g.translate(0, -spin.x * 12);
      g.scale(Math.max(0.03, Math.abs(c)) * big, big);
      if (c > 0) stage.put(front, 0, 0, { s: 2.6 });
      else {
        stage.box(-52, -93, 104, 186, "#f3e0a8", { line: 4 });
        g.fillStyle = "#fffdf8";
        g.strokeStyle = stage.INK;
        g.lineWidth = 2;
        g.beginPath();
        g.rect(-45, -82, 90, 162);
        g.fill();
        g.stroke();
        stage.text("Ingredients", 0, -66, 13);
        stage.line([-32, -56, 32, -56], 1.6);
        ["wheat flour,", "water, oats,", "Sugars (honey)", "barley, yeast,", "salt"].forEach(
          (t, i) => stage.text(t, 0, -38 + i * 23, 11.6, { weight: i ? 500 : 700 }),
        );
      }
      g.restore();
      const b = Math.sin(boom.x) * 0.08;
      stage.put(horn, 280, 184, { s: 2.35, r: -0.06 + b * 0.5, sx: 1 + b, sy: 1 + b });
      if (loud) {
        const o = stage.clamp(1.2 - Math.abs(boom.v) * 0.02, 0, 1),
          t = words[(loud - 1) % 3];
        stage.label(t, 280, 62, {
          opacity: o,
          size: t.length > 14 ? 21 : 26,
          background: "#f0c64a",
        });
        stage.line([318, 84, 330, 104], 2.6);
      }
    },
  };
};
