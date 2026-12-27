// Vitamin C helps iron. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const r = 27,
    L = 100,
    body = stage.part([18, 69.8, 27, 43, 39, 31, 85.6, 31, 92.8, 60, 88, 69.8]),
    wheel = stage.part([78, 87.5, 17.4]),
    bump = (x, a, w, h) => h * Math.exp(-(((x - a) / w) ** 2)),
    ground = (x) =>
      214 -
      bump(x, 40, 104, 74) -
      bump(x, -24, 28, 80) -
      bump(x, 216, 28, 12) -
      bump(x, 420, 58, 150),
    slope = (x) => (ground(x + 2) - ground(x - 2)) / 4;
  let s = 106,
    v = 0,
    free = false;
  const tilt = [stage.spring(0, 130, 12), stage.spring(0, 130, 12)],
    on = [null, null],
    lines = ["", spoken[1], ""];
  let drive = null;
  const axle = (i) => {
    const x = s + (i ? L / 2 : -L / 2);
    return { x, y: ground(x) - stage.mix(9, r, tilt[i].x) };
  };
  const toys = [250, 316].map((x) =>
    stage.toy({
      x,
      y: ground(x) - r,
      r: 30,
      a: x,
      drop: (t) => {
        const i = [0, 1]
          .filter((q) => !on[q])
          .sort(
            (a, b) =>
              Math.hypot(axle(a).x - t.x, axle(a).y - t.y) -
              Math.hypot(axle(b).x - t.x, axle(b).y - t.y),
          )[0];
        if (i === undefined || Math.hypot(axle(i).x - t.x, axle(i).y - t.y) > 64) return false;
        on[i] = t;
        t.on = true;
        tilt[i].to = 1;
        stage.sparks(t.x, t.y, 34);
        if (on[0] && on[1]) {
          free = true;
          stage.say(spoken[2]);
          stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 2300);
        } else stage.say(lines[1]);
        return true;
      },
    }),
  );
  return {
    hot: (x, y) => free && Math.abs(x - s) < 90,
    down: (x, y) => {
      if (!free || Math.abs(x - s) > 100) return false;
      drive = x - s;
      return true;
    },
    move(x) {
      v += ((x - drive - s) * 14 - v * 0.5) * 0.1;
    },
    up() {
      drive = null;
    },
    next() {
      const i = on[0] ? 1 : 0,
        t = toys.find((q) => !q.on);
      if (!t) return 2400;
      const a = axle(i);
      return stage.fly(t, a.x, a.y);
    },
    tick(dt) {
      if (free && !stage.isStill()) {
        const m = slope(s);
        v += (m / Math.hypot(1, m)) * 1100 * dt;
        v *= Math.exp(-dt * 0.42);
        s += v * dt;
        if (s < 74) {
          s = 74;
          v = Math.abs(v) * 0.4;
        }
        if (s > 306) {
          s = 306;
          v = -Math.abs(v) * 0.4;
        }
        on.forEach((t) => {
          t.a += (v * dt) / r;
        });
        if (Math.abs(v) < 4 && Math.abs(slope(s)) < 0.03) v = 0;
      }
      on.forEach((t, i) => {
        if (t) {
          const a = axle(i);
          t.x = t.tx = a.x;
          t.y = t.ty = a.y;
        }
      });
      return !!v || (free && Math.abs(slope(s)) > 0.03 && !stage.isStill());
    },
    draw() {
      const g = stage.pen;
      g.save();
      g.fillStyle = "#fffdf8";
      g.beginPath();
      g.moveTo(-10, 300);
      for (let x = -10; x <= 410; x += 6) g.lineTo(x, ground(x));
      g.lineTo(410, 300);
      g.closePath();
      g.fill();
      g.strokeStyle = stage.INK;
      g.lineWidth = 3.8;
      g.stroke();
      g.restore();
      for (let i = 0; i < 9; i++) {
        const x = 16 + i * 46,
          y = ground(x) + 16 + (i % 3) * 10;
        stage.line([x, y, x + 15, y + slope(x) * 15], 2.2, "#c9c3b8");
      }
      const A = axle(0),
        B = axle(1),
        an = Math.atan2(B.y - A.y, B.x - A.x);
      g.save();
      g.translate((A.x + B.x) / 2, (A.y + B.y) / 2);
      g.rotate(an);
      stage.put(body, 0, -11, { s: 1.95, ay: 1 });
      stage.line([78, -8, 96, -8, 106, -26, 107, -34], 3);
      stage.disc(107, -40, 6.5, "#d95b43", { line: 2.4 });
      stage.box(-78, -14, 156, 15, "#a87650", { line: 3.4 });
      g.restore();
      [A, B].forEach((a, i) => {
        if (!on[i]) {
          g.save();
          g.lineWidth = 2.8;
          g.strokeStyle = stage.INK;
          g.fillStyle = "#fffdf8";
          g.beginPath();
          g.arc(a.x, a.y, stage.held ? r : 7, 0, 7);
          if (stage.held) {
            g.setLineDash([5, 6]);
            g.stroke();
          } else {
            g.fill();
            g.stroke();
          }
          g.restore();
        }
      });
      toys.forEach((t) => stage.put(wheel, t.x, t.y, { s: 1.6 * (1 + t.grow * 0.1), r: t.a }));
    },
  };
};
