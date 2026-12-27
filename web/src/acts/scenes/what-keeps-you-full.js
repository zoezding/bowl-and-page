// What keeps you full. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const KIND = [
      { n: written[0], neck: 0.215, thick: 0, c: ["#ee9544", "#f3b04f"] },
      { n: written[1], neck: 0.118, thick: 9, c: ["#f0c64a", "#a87650", "#fdfbf4", "#d8ab6b"] },
    ],
    N = 24,
    R = 0.076,
    B = 0.6,
    A = 92,
    X = [104, 296],
    Y = 122,
    dot = {};
  const wide = (y, n) => {
      const u = Math.min(1, Math.abs(y) / 0.8);
      return n + (B - n) * u * u * (3 - 2 * u);
    },
    kinds = KIND.map((o, i) => {
      const r = stage.seeded(20 + i);
      return Object.assign({}, o, {
        b: Array.from({ length: N }, (_, j) => ({
          x: (r() - 0.5) * 0.5,
          y: 0.3 + r() * 0.5,
          vx: 0,
          vy: 0,
          c: o.c[j % o.c.length],
          a: r() * 6,
        })),
      });
    });
  let th = 0,
    to = 0,
    vt = 0,
    hand = null,
    rest = 0,
    turned = false,
    all = 0;
  const turn = () => {
    to = Math.round(to / Math.PI) * Math.PI + Math.PI;
    turned = true;
    rest = 0;
    stage.say(spoken[1]);
    stage.wake();
    return 5200;
  };
  const shape = (n) => {
    const g = stage.pen;
    g.beginPath();
    for (let i = -16; i <= 16; i++) g.lineTo(wide((i / 16) * 0.86, n) * A, (i / 16) * 0.86 * A);
    for (let i = 16; i >= -16; i--) g.lineTo(-wide((i / 16) * 0.86, n) * A, (i / 16) * 0.86 * A);
    g.closePath();
  };
  return {
    side: true,
    hot: () => true,
    down(x, y) {
      const c = x > 200 ? X[1] : X[0];
      hand = { c, a: Math.atan2(y - Y, x - c), th, gone: 0 };
      return true;
    },
    move(x, y) {
      const a = Math.atan2(y - Y, x - hand.c);
      let d = a - hand.a;
      d -= Math.round(d / 6.2832) * 6.2832;
      hand.a = a;
      hand.th += d;
      hand.gone += Math.abs(d);
    },
    up(z, m) {
      const h = hand;
      hand = null;
      if (m < 6) return turn();
      to = Math.round(h.th / Math.PI) * Math.PI;
      if (Math.abs(to - Math.round(to / 6.2832) * 6.2832) > 1) {
        turned = true;
        stage.say(spoken[1]);
      }
    },
    next: () => (turned ? 1500 : turn()),
    tick(dt) {
      const old = th;
      if (hand) th += (hand.th - th) * (1 - Math.exp(-dt * 24));
      else {
        vt += ((to - th) * 42 - vt * 9) * dt;
        th += vt * dt;
        if (stage.isStill()) {
          th = to;
          vt = 0;
        }
      }
      const n = 5,
        d = dt / n,
        gx = Math.sin(th) * 3.4,
        gy = Math.cos(th) * 3.4;
      let go = Math.abs(th - old) > 0.0004;
      const dir = Math.cos(th) > 0 ? 1 : -1,
        up = Math.abs(Math.cos(th)) > 0.8;
      kinds.forEach((o) => {
        if (o.thick) {
          const hi = o.b.filter((p) => p.y * dir < -0.02);
          if (o.pass && (o.pass.y * dir > 0.2 || !up)) o.pass = null;
          if (hi.length && up) {
            go = true;
            o.wait = (o.wait || 0) + dt;
            if (!o.pass && o.wait > 0.22) {
              o.pass = hi.sort((p, q) => q.y * dir - p.y * dir)[0];
              o.wait = 0;
            }
          }
          if (turned && up && !hi.length && !stage.isOver) {
            all += dt;
            if (all > 0.5) stage.done(spoken[2]);
          }
        }
        for (let s = 0; s < n; s++) {
          o.b.forEach((p) => {
            if (p === o.pass) p.vx -= p.x * 60 * d;
            p.vx += gx * d;
            p.vy += gy * d;
            if (o.thick) {
              const c = Math.exp(-((p.y / 0.2) ** 2));
              p.vx *= Math.exp(-d * o.thick * c);
              p.vy *= Math.exp(-d * o.thick * c * 1.9);
            }
            p.ox = p.x;
            p.oy = p.y;
            p.x += p.vx * d;
            p.y += p.vy * d;
          });
          for (let it = 0; it < 3; it++) {
            for (let i = 0; i < N; i++)
              for (let j = i + 1; j < N; j++) {
                const a = o.b[i],
                  c = o.b[j];
                if (a === o.pass || c === o.pass) continue;
                const x = c.x - a.x,
                  y = c.y - a.y,
                  q = x * x + y * y;
                if (q < 4 * R * R && q > 1e-9) {
                  const l = Math.sqrt(q),
                    e = (2 * R - l) / 2 / l;
                  a.x -= x * e;
                  a.y -= y * e;
                  c.x += x * e;
                  c.y += y * e;
                }
              }
            o.b.forEach((p) => {
              const w = wide(p.y, o.neck),
                m = (wide(p.y + 0.01, o.neck) - wide(p.y - 0.01, o.neck)) / 0.02,
                l = Math.hypot(1, m),
                q = (w - Math.abs(p.x)) / l;
              if (q < R) {
                const e = (R - q) / l;
                p.x -= Math.sign(p.x || 1) * e;
                p.y += m * e;
              }
              p.y = stage.clamp(p.y, -0.86 + R, 0.86 - R);
            });
          }
          o.b.forEach((p) => {
            p.vx = ((p.x - p.ox) / d) * 0.996;
            p.vy = ((p.y - p.oy) / d) * 0.996;
            const v = Math.hypot(p.vx, p.vy);
            if (v > 4) {
              p.vx *= 4 / v;
              p.vy *= 4 / v;
            }
            p.a += (((p.vx * Math.cos(th) - p.vy * Math.sin(th)) * d) / R) * 0.5;
            if (v > 0.05) go = true;
          });
        }
      });
      rest = go ? 0 : rest + dt;
      return !!hand || rest < 0.6;
    },
    draw() {
      const g = stage.pen;
      kinds.forEach((o, i) => {
        g.save();
        g.translate(X[i], Y);
        g.rotate(th);
        g.lineJoin = g.lineCap = "round";
        g.fillStyle = "rgba(255,253,248,.94)";
        shape(o.neck);
        g.fill();
        o.b.forEach((p) => stage.disc(p.x * A, p.y * A, R * A, p.c, { line: 1.5, gap: 3.4 }));
        g.strokeStyle = stage.INK;
        g.lineWidth = 3.4;
        shape(o.neck);
        g.stroke();
        [-1, 1].forEach((s) =>
          stage.box(-A * 0.72, s * A * 0.94 - A * 0.085, A * 1.44, A * 0.17, "#a87650", {
            line: 3.2,
            round: 4,
          }),
        );
        g.restore();
        stage.text(o.n, X[i], 246, 17);
      });
    },
  };
};
