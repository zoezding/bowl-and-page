// Two kinds of vitamins. The words are in `content/sections/`, under `animation`.
import { fill, inTurn } from "../tools";

export const foods = {};

const dropPath = (x, y, s) => {
  const p = new Path2D();
  p.moveTo(x, y - 96 * s);
  p.bezierCurveTo(x + 14 * s, y - 56 * s, x + 64 * s, y - 20 * s, x + 66 * s, y + 24 * s);
  p.bezierCurveTo(x + 66 * s, y + 68 * s, x + 32 * s, y + 88 * s, x, y + 88 * s);
  p.bezierCurveTo(x - 32 * s, y + 88 * s, x - 66 * s, y + 68 * s, x - 66 * s, y + 24 * s);
  p.bezierCurveTo(x - 64 * s, y - 20 * s, x - 14 * s, y - 56 * s, x, y - 96 * s);
  p.closePath();
  return p;
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const C = [
      [104, 160],
      [296, 160],
    ],
    j = [stage.spring(0, 160, 7), stage.spring(0, 160, 7)],
    inside = [0, 0],
    names = [written[2], written[5], written[3], written[4], written[7], written[6]],
    home = [written[3], written[2]],
    seats = [
      [
        [-24, 34],
        [24, 34],
      ],
      [
        [-26, 18],
        [26, 18],
        [-22, 58],
        [24, 58],
      ],
    ];
  const toys = names.map((n, i) =>
    stage.toy({
      n,
      x: 60 + i * 56,
      y: 28,
      r: 19,
      side: home.includes(n) ? 0 : 1,
      drop: (t) => {
        const s = t.x < 200 ? 0 : 1;
        if (Math.hypot(t.x - C[s][0], t.y - C[s][1]) > 92) return false;
        j[s].v += 5;
        if (s !== t.side) {
          stage.say(fill(spoken[1], { letter: t.n, liquid: s ? "fat" : "water" }));
          return false;
        }
        const q = seats[s][inside[s]++];
        t.fix(C[s][0] + q[0], C[s][1] + q[1]);
        stage.sparks(t.tx, t.ty, 22);
        stage.say(s ? spoken[3] : spoken[2]);
        if (inside[0] + inside[1] === 6) stage.done(spoken[4]);
        return true;
      },
    }),
  );
  return {
    draw() {
      [
        ["#7fb3dc", written[0]],
        ["#f0c64a", written[1]],
      ].forEach(([c, w], i) => {
        const g = stage.pen;
        g.save();
        g.translate(C[i][0], C[i][1]);
        g.scale(1 + Math.sin(j[i].x) * 0.03, 1 - Math.sin(j[i].x) * 0.03);
        g.translate(-C[i][0], -C[i][1]);
        stage.shadow(C[i][0], 252, 52);
        stage.crayon(dropPath(C[i][0], C[i][1], 1), c, [C[i][0] - 70, 60, C[i][0] + 70, 250], {
          gap: 8,
          line: 4,
        });
        g.restore();
        stage.text(w, C[i][0], C[i][1] - 22, 17);
      });
      toys.forEach((t) => {
        stage.disc(t.x, t.y, 18 + t.grow * 3, t.on ? (t.side ? "#f7dc84" : "#bcd8ee") : "#efe9dd", {
          line: 2.6,
        });
        stage.text(t.n, t.x, t.y + 1, 21);
      });
    },
    next: inTurn(stage, toys, (t) => C[t.side]),
  };
};
