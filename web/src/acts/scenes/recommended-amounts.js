// Recommended amounts. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const ruler = stage.part([6, 79, 116, 100]),
    v = stage.spring(70, 70, 13),
    rnd = stage.seeded(17),
    bell = (x) => 128 * Math.exp(-(((x - 176) / 56) ** 2)),
    P = [];
  let end = false;
  for (let i = 0; i < 74; i++) {
    const u = (i + 0.5) / 74,
      z = Math.sign(u - 0.5) * Math.sqrt(-2 * Math.log(2 * Math.min(u, 1 - u) * 0.98)) * 0.82,
      x = 176 + z * 39.6,
      h = bell(x) - 14;
    P.push([
      x,
      192 - 8 - rnd() * Math.max(0, h),
      ["#7fb3dc", "#d95b43", "#54985a", "#8a6bb1", "#ee9544"][i % 5],
    ]);
  }
  const share = (x) => {
    const z = (x - 176) / 39.6,
      t = 1 / (1 + 0.2316419 * Math.abs(z)),
      q =
        1 -
        0.39894 *
          Math.exp((-z * z) / 2) *
          t *
          (0.31938 + t * (-0.35656 + t * (1.78148 + t * (-1.82126 + t * 1.33027))));
    return Math.round(100 * (z < 0 ? 1 - q : q));
  };
  const word = () => {
    const s = share(v.to);
    if (s >= 97 && !end) {
      end = true;
      stage.later(
        () => {
          stage.sparks(v.x, 70, 30);
          stage.done(spoken[3]);
        },
        stage.isStill() ? 0 : 700,
      );
    } else if (!end) stage.say(s < 45 ? spoken[1] : spoken[2]);
  };
  return {
    side: true,
    hot: () => true,
    down(x) {
      v.to = stage.clamp(x, 40, 340);
      word();
      return true;
    },
    move(x) {
      v.to = stage.clamp(x, 40, 340);
      word();
    },
    next() {
      v.to = v.to < 170 ? 178 : 252;
      word();
      return end ? 1500 : 1300;
    },
    draw() {
      const g = stage.pen,
        p = new Path2D();
      p.moveTo(30, 194);
      for (let x = 30; x <= 330; x += 6) p.lineTo(x, 192 - bell(x));
      p.lineTo(330, 194);
      p.closePath();
      stage.crayon(p, "#f3e6bd", [30, 60, 330, 194], { gap: 9, line: 0, wash: "60" });
      g.save();
      g.beginPath();
      g.rect(0, 0, v.x, 280);
      g.clip();
      stage.crayon(p, "#f0c64a", [30, 60, 330, 194], { gap: 9, line: 0 });
      g.restore();
      g.strokeStyle = stage.INK;
      g.lineWidth = 3.8;
      g.stroke(p);
      P.forEach(([x, y, c]) => {
        const on = x < v.x;
        g.globalAlpha = on ? 1 : 0.55;
        stage.disc(x, y, 4.4, on ? c : "#e6e1d6", { line: 1.4 });
        g.globalAlpha = 1;
      });
      stage.put(ruler, 186, 214, { s: 3.05, sy: 0.74 });
      stage.line([v.x, 44, v.x, 196], 4, "#6e2b34");
      stage.disc(v.x, 40, 13, "#6e2b34", { line: 3 });
      stage.text(
        fill(written[0], { covered: share(v.x) }),
        v.x < 250 ? v.x + 22 : v.x - 22,
        40,
        20,
        { align: v.x < 250 ? "left" : "right" },
      );
      stage.text(written[1], 200, 262, 16);
    },
  };
};
