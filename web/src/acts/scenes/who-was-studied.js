// Who was studied. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const pawn = stage.part(
      [37, 70.2, 9.4],
      [33.4, 77, 40.6, 77, 44.4, 88, 48, 99.6, 26.4, 99.6, 30.4, 88],
    ),
    one = stage.part([60, 67.6, 11.4], [54, 76, 66, 76, 69, 90, 73.6, 104, 46.6, 104, 51, 90]),
    pos = [
      [70, 104],
      [148, 104],
      [252, 104],
      [330, 104],
      [34, 214],
      [112, 214],
      [200, 222],
      [288, 214],
      [366, 214],
    ],
    tint = [
      "#7fb3dc",
      "#a5bd4d",
      "#f0c64a",
      "#f4a9b2",
      "#8a6bb1",
      "#5a7fc0",
      "",
      "#d95b43",
      "#54985a",
    ],
    inn = { 6: stage.spring(1) };
  const n = () => Object.keys(inn).length,
    go = (i) => {
      if (inn[i]) return;
      const z = stage.spring(0, 60, 9);
      z.to = 1;
      inn[i] = z;
      stage.sparks(pos[i][0], pos[i][1] - 30, 26);
      const c = n();
      stage.say(c < 4 ? fill(spoken[1], { count: c }) : c < 9 ? spoken[2] : "");
      if (c === 9) stage.done(spoken[3]);
    };
  return {
    tap(x, y) {
      let b = -1,
        e = 48;
      pos.forEach((p, i) => {
        const d = Math.hypot(p[0] - x, p[1] - 6 - y);
        if (d < e) {
          e = d;
          b = i;
        }
      });
      if (b >= 0) go(b);
    },
    hot: () => true,
    next() {
      const o = [5, 7, 1, 2, 4, 8, 0, 3].find((i) => !inn[i]);
      if (o === undefined) return 0;
      go(o);
      return n() < 5 ? 1000 : 520;
    },
    draw() {
      const g = stage.pen;
      pos.forEach(([x, y], i) => {
        const z = inn[i] ? inn[i].x : 0,
          up = Math.sin(stage.clamp(z, 0, 1) * Math.PI) * 14,
          s = i === 6 ? 2.1 : i < 4 ? 1.95 : 2.15;
        stage.shadow(x, y + 40, 26);
        if (i === 6) {
          stage.put(one, x, y + 44, { s, ay: 1 });
          return;
        }
        stage.put(pawn, x, y + 42 - up, { s, ay: 1 });
        if (z > 0.02) {
          const h = 40 * s,
            top = y + 42 - up - h;
          g.save();
          g.globalCompositeOperation = "multiply";
          g.globalAlpha = stage.clamp(z, 0, 1) * 0.78;
          g.fillStyle = tint[i];
          g.beginPath();
          g.arc(x - 0.3 * s, top + 9.6 * s, 7.6 * s, 0, 7);
          g.fill();
          g.beginPath();
          g.moveTo(x - 3.4 * s, top + 17.4 * s);
          g.lineTo(x + 3.8 * s, top + 17.4 * s);
          g.lineTo(x + 6 * s, top + 27 * s);
          g.lineTo(x + 9.6 * s, top + 37.5 * s);
          g.lineTo(x - 9.8 * s, top + 37.5 * s);
          g.lineTo(x - 6 * s, top + 27 * s);
          g.closePath();
          g.fill();
          g.restore();
        }
      });
    },
  };
};
