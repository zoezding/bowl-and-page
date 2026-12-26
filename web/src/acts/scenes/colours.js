// Colours. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const pal = stage.part([13, 13, 114, 107]),
    P = [
      [66, 38, "#ee9544", spoken[1], written[0]],
      [27, 68, "#54985a", spoken[2], written[1]],
      [37, 40, "#d95b43", spoken[3], written[2]],
      [40, 88, "#5a7fc0", spoken[4], written[3]],
      [56, 81, "#fbf6ea", spoken[5], written[4]],
    ],
    done = [];
  const go = (i) => {
    if (done.some((d) => d.i === i)) return;
    const z = stage.spring(0, 26, 10);
    z.to = 1;
    done.push({ i, z });
    stage.sparks(...spot(i), 24, 8);
    stage.say(P[i][3]);
    if (done.length === 5) stage.later(() => stage.done(spoken[6]), stage.isStill() ? 0 : 2300);
  };
  const spot = (i) => [128 + (P[i][0] - 60) * 2.15, 140 + (P[i][1] - 60) * 2.15];
  return {
    hot: (x, y) => P.some((p, i) => Math.hypot(spot(i)[0] - x, spot(i)[1] - y) < 26),
    tap(x, y) {
      let b = -1,
        e = 40;
      P.forEach((p, i) => {
        const [a, c] = spot(i),
          d = Math.hypot(a - x, c - y);
        if (d < e) {
          e = d;
          b = i;
        }
      });
      if (b >= 0) go(b);
    },
    next() {
      const i = P.findIndex((p, v) => !done.some((d) => d.i === v));
      if (i < 0) return 2400;
      go(i);
      return 1900;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(128, 254, 86);
      stage.put(pal, 128 + 3.5 * 2.15, 140, { s: 2.15 });
      g.save();
      g.translate(318, 140);
      g.rotate(0.03);
      g.fillStyle = "rgba(30,43,58,.12)";
      g.fillRect(-56, -112, 122, 236);
      g.fillStyle = "#fffdf8";
      g.strokeStyle = stage.INK;
      g.lineWidth = 3.2;
      g.beginPath();
      g.rect(-62, -118, 122, 236);
      g.fill();
      g.stroke();
      done.forEach((d, v) => {
        const y = -92 + v * 46,
          c = P[d.i][2],
          n = 9;
        g.save();
        g.beginPath();
        g.rect(-60, y - 24, 118 * d.z.x, 48);
        g.clip();
        g.strokeStyle = c === "#fbf6ea" ? "#e6dcc4" : c;
        g.lineWidth = 6;
        g.lineCap = g.lineJoin = "round";
        g.beginPath();
        for (let i = 0; i <= n; i++) g.lineTo(-53 + (i * 30) / n, y + (i % 2 ? 9 : -9));
        g.stroke();
        g.restore();
        stage.text(P[d.i][4], -15, y + 1, 14, { align: "left", opacity: (d.z.x - 0.3) * 2 });
      });
      g.restore();
    },
  };
};
