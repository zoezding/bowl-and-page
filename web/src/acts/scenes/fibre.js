// Fibre. The words are in `content/sections/`, under `animation`.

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
  const stalks = stage.part([4, 11, 100, 41], [28, 34, 84, 113]),
    ropes = [0, 1, 2].map((i) => {
      const x = [152, 252, 236][i],
        y = 98;
      return { r: rope(15, 10.5, x, y), x, y, t: null, off: 0 };
    });
  let n = 0;
  ropes.forEach((o, i) => {
    o.t = stage.toy({
      x: [126, 300, 274][i],
      y: [110, 118, 70][i],
      r: 22,
      drop: () => o.off > 0.98,
    });
  });
  const pulled = (o) => {
    if (o.off > 0.98) return;
    const d = Math.hypot(o.t.x - o.t.hx, o.t.y - o.t.hy);
    o.off = Math.max(o.off, stage.clamp(d / 92, 0, 1));
    if (o.off > 0.98) {
      o.t.on = true;
      n++;
      stage.sparks(o.t.x, o.t.y, 20);
      if (n === 3) stage.done(spoken[2]);
      else stage.say(spoken[1]);
    }
  };
  return {
    tick(dt) {
      let b = false;
      ropes.forEach((o) => {
        if (o.t.auto || stage.held === o.t) pulled(o);
        const stay = Math.round((1 - o.off) * 14);
        if (
          o.r.step(
            dt,
            (p) => {
              if (o.off < 0.98)
                for (let i = 14; i > 14 - stay; i--) {
                  p[i].x = o.x + (o.x < 200 ? 5 : -3) * Math.sin(i / 5);
                  p[i].y = o.y + i * 10.5;
                }
              if (o.off < 0.98) {
                p[0].x = o.t.x;
                p[0].y = o.t.y;
              }
              p.forEach((q) => {
                if (q.y > 264) {
                  q.y = 264;
                  q.px = q.x;
                }
              });
            },
            700,
          )
        )
          b = true;
      });
      return b;
    },
    next() {
      const o = ropes.find((q) => q.off < 0.98 && !q.t.auto);
      if (!o) return 0;
      if (stage.isStill()) {
        const i = ropes.indexOf(o);
        o.t.go([10, 240, 250][i], 264);
        o.t.x = o.t.tx;
        o.t.y = o.t.ty;
        o.r.p.forEach((q, j) => {
          q.x = q.px = [10, 240, 250][i] + j * 9;
          q.y = q.py = 264;
        });
        pulled(o);
        return 1600;
      }
      stage.fly(o.t, o.x < 200 ? 40 : 366, 190);
      return 1200;
    },
    draw() {
      stage.shadow(196, 262, 62);
      stage.show(stalks, { s: 2.1 });
      ropes.forEach((o) => {
        const q = o.r.p.flatMap((p) => [p.x, p.y]);
        stage.line(q, 6.5);
        stage.line(q, 3, "#a5bd4d");
        if (o.off < 0.98) stage.disc(o.t.x, o.t.y, 8 + o.t.grow * 3, "#a5bd4d", { line: 2.2 });
      });
    },
  };
};
