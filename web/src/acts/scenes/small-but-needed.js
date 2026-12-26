// Small but needed. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const lens = stage.part([13, 11, 90, 90], [70, 70, 104, 104]),
    piles = [
      [84, written[0], "#ffffff", spoken[1]],
      [204, written[1], "#eef3f6", spoken[2]],
      [322, written[2], "#f6cfd0", spoken[3]],
    ],
    seen = {},
    rnd = stage.seeded(6),
    grain = piles.map(() =>
      Array.from({ length: 40 }, (_, i) => {
        const u = rnd() * 2 - 1,
          v = rnd();
        return [u * 44 * (1 - v * 0.85), -v * 40, rnd() * 1.5, rnd() < 0.4];
      }),
    );
  let leg = 0;
  const look = (t) =>
    piles.forEach((p, i) => {
      if (Math.hypot(t.x - 20 - p[0], t.y - 20 - 200) < 40 && !seen[i]) {
        seen[i] = 1;
        stage.say(p[3]);
        if (Object.keys(seen).length === 3)
          stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 1700);
      }
    });
  const t = stage.toy({
    x: 300,
    y: 84,
    r: 66,
    drop: (q) => {
      q.hx = q.x;
      q.hy = q.y;
      look(q);
      return false;
    },
  });
  const heap = (z, lx, ly) => {
    const g = stage.pen;
    piles.forEach((p, i) => {
      grain[i].forEach(([u, v, a, io]) => {
        const x = p[0] + u,
          y = 226 + v,
          s = 2.3;
        if (lx !== undefined && Math.hypot(x - lx, y - ly) > 60 / z) return;
        g.save();
        g.translate(x, y);
        g.rotate(a);
        g.fillStyle = p[2];
        g.strokeStyle = stage.INK;
        g.lineWidth = lx === undefined ? 0.9 : 0.5;
        g.beginPath();
        g.rect(-s, -s, s * 2, s * 2);
        g.fill();
        g.stroke();
        if (lx !== undefined && i === 0 && io) {
          g.fillStyle = "#8a6bb1";
          g.beginPath();
          g.arc(0, 0, 1.15, 0, 7);
          g.fill();
          g.lineWidth = 0.35;
          g.stroke();
        }
        g.restore();
      });
    });
  };
  return {
    over: look,
    tick() {
      if (t.auto) look(t);
    },
    next() {
      const i = piles.findIndex((p, v) => !seen[v]);
      if (i < 0) return 2000;
      stage.fly(t, piles[i][0] + 20, 220);
      if (stage.isStill()) {
        t.x = piles[i][0] + 20;
        t.y = 220;
        look(t);
      }
      t.hx = piles[i][0] + 20;
      t.hy = 220;
      return 2100;
    },
    draw() {
      const g = stage.pen;
      stage.line([14, 230, 386, 230], 3.4);
      piles.forEach((p) => stage.text(p[1], p[0], 254, 16));
      heap(1);
      const cx = t.x - 20,
        cy = t.y - 20,
        z = 3.6;
      g.save();
      g.beginPath();
      g.arc(cx, cy, 63, 0, 7);
      g.fillStyle = "#fffdf8";
      g.fill();
      g.clip();
      g.translate(cx, cy);
      g.scale(z, z);
      g.translate(-cx, -cy - 6);
      g.fillStyle = "#e9e4f3";
      g.fillRect(cx - 40, 230, 80, 40);
      heap(z, cx, cy + 6);
      g.restore();
      g.save();
      g.beginPath();
      g.rect(-50, -50, 500, 400);
      g.moveTo(cx + 63.5, cy);
      g.arc(cx, cy, 63.5, 0, Math.PI * 2);
      g.clip("evenodd");
      stage.put(lens, cx + 5.5 * 2.02, cy + 7.4 * 2.02, { s: 2.02 });
      g.restore();
      g.save();
      g.strokeStyle = "rgba(30,43,58,.35)";
      g.lineWidth = 3;
      g.lineCap = "round";
      g.beginPath();
      g.arc(cx, cy, 51, 3.3, 4.2);
      g.stroke();
      g.restore();
    },
  };
};
