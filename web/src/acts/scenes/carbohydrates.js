// Carbohydrates. The words are in `content/sections/`, under `animation`.

export const foods = {};

// a string of points that hangs, for chains and threads
const rope = (n, gap, x, y) => {
  const p = Array.from({ length: n }, (_, i) => ({
    x: x + (i % 2),
    y: y + i * gap,
    px: x,
    py: y + i * gap,
  }));
  return {
    p,
    gap,
    step(dt, pin, grav = 900, cut) {
      const f = Math.min(dt, 0.02);
      p.forEach((q) => {
        const vx = (q.x - q.px) * 0.965,
          vy = (q.y - q.py) * 0.965;
        q.px = q.x;
        q.py = q.y;
        q.x += vx;
        q.y += vy + grav * f * f;
      });
      for (let stage = 0; stage < 14; stage++) {
        pin(p);
        for (let i = 1; i < n; i++) {
          if (cut && cut(i)) continue;
          const a = p[i - 1],
            b = p[i],
            dx = b.x - a.x,
            dy = b.y - a.y,
            d = Math.hypot(dx, dy) || 1,
            e = (d - gap) / d / 2;
          a.x += dx * e;
          a.y += dy * e;
          b.x -= dx * e;
          b.y -= dy * e;
        }
      }
      pin(p);
      return p.some((q) => Math.abs(q.x - q.px) + Math.abs(q.y - q.py) > 0.08);
    },
  };
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const bowl = stage.part([
      25, 70, 24, 60, 33, 52.5, 42, 51, 49, 49.6, 58, 47.4, 68, 49.6, 79, 52.5, 86, 57, 90, 68, 96,
      68, 95, 80, 80, 104, 78, 108, 44, 108, 40, 102, 22, 86, 18, 68,
    ]),
    N = 11,
    r = rope(N, 23, 200, 108),
    free = [];
  let out = 0,
    split = false,
    hum = 0;
  const t = stage.toy({ x: 200, y: 104, r: 24, drop: () => !!split });
  const pull = () => {
    if (split) return;
    const len = Math.hypot(t.x - 200, t.y - 128);
    out = Math.max(out, stage.clamp(len / 23, 1, N));
    if (len > 40) stage.say(spoken[1]);
    if (len > 118) {
      split = true;
      t.on = true;
      r.p.forEach((q, i) =>
        free.push({
          x: q.x,
          y: q.y,
          vx: (i - 5) * 13 + Math.sin(i * 3) * 20,
          vy: -60 - ((i * 37) % 60),
          a: i,
        }),
      );
      stage.sparks(t.x, t.y, 34);
      stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 700);
    }
  };
  return {
    over: pull,
    tick(dt) {
      hum += dt;
      if (split) {
        let b = false;
        free.forEach((f) => {
          f.vx *= 0.97;
          f.vy *= 0.97;
          f.x += f.vx * dt;
          f.y += f.vy * dt;
          f.a += dt * 0.6;
          if (f.x < 24 || f.x > 376) f.vx *= -1;
          if (f.y < 22) f.vy = Math.abs(f.vy);
          if (Math.abs(f.vx) + Math.abs(f.vy) > 3) b = true;
        });
        return b;
      }
      pull();
      return r.step(
        dt,
        (p) => {
          p[N - 1].x = t.x;
          p[N - 1].y = t.y;
          p[0].x = 200;
          p[0].y = 150;
        },
        500,
      );
    },
    next() {
      if (!split) stage.fly(t, 330, 34);
      return 1800;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(200, 268, 86);
      if (!split) {
        g.save();
        g.beginPath();
        g.rect(0, 0, 400, 172);
        g.clip();
        stage.line(
          r.p.flatMap((q) => [q.x, q.y]),
          3,
        );
        r.p.forEach((q, i) =>
          stage.hexagon(
            q.x,
            q.y,
            14 + (i === N - 1 ? t.grow * 3 : 0),
            i === N - 1 ? "#fbf3e2" : "#ee9544",
            i * 0.3,
          ),
        );
        g.restore();
      }
      stage.put(bowl, 200, 204, { s: 2.05 });
      free.forEach((f) => stage.hexagon(f.x, f.y, 14, "#fbf3e2", f.a));
      if (!split) stage.hexagon(t.x, t.y, 15 + t.grow * 3, "#fbf3e2", 0);
    },
  };
};
