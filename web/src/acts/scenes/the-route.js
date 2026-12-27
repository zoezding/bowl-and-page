// The route. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const body = stage.part([
      20, 60, 30, 40, 45, 30, 50, 4, 64, 4, 64, 32, 78, 50, 90, 50, 95, 55, 98, 66, 94, 72, 92, 80,
      95, 95, 88, 103.5, 68, 104, 64, 117, 52, 117, 50, 100, 30, 97, 24, 80,
    ]),
    pts = [
      [57, 8],
      [57, 20],
      [57, 34],
      [56, 46],
      [46, 56],
      [50, 64],
      [66, 62],
      [82, 58],
      [92, 61],
      [91, 69],
      [78, 74],
      [52, 77],
      [33, 81],
      [34, 87],
      [52, 87],
      [76, 83],
      [87, 88],
      [84, 96],
      [70, 97],
      [61, 101],
      [58, 113],
    ].map((p) => stage.placeOf(p[0], p[1])),
    L = [0];
  for (let i = 1; i < pts.length; i++)
    L.push(L[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
  const total = L[L.length - 1],
    at = (d) => {
      let i = 1;
      while (i < L.length - 1 && L[i] < d) i++;
      const t = (d - L[i - 1]) / (L[i] - L[i - 1]);
      return [stage.mix(pts[i - 1][0], pts[i][0], t), stage.mix(pts[i - 1][1], pts[i][1], t)];
    },
    out = [],
    rnd = stage.seeded(4);
  let d = 0,
    to = 0,
    show = false,
    far = 0;
  const word = () => {
    const q = d / total;
    if (q > 0.99) stage.done(spoken[4]);
    else if (q > 0.42) stage.say(spoken[3]);
    else if (q > 0.13) stage.say(spoken[2]);
    else if (q > 0.01) stage.say(spoken[1]);
  };
  const nearTo = (x, y) => {
    let b = d,
      e = 1e9;
    for (let q = Math.max(0, d - 60); q < Math.min(total, d + 70); q += 3) {
      const p = at(q),
        z = Math.hypot(p[0] - x, p[1] - y);
      if (z < e) {
        e = z;
        b = q;
      }
    }
    return b;
  };
  return {
    hot: (x, y) => {
      const p = at(d);
      return Math.hypot(p[0] - x, p[1] - y) < 34;
    },
    down: (x, y) => {
      const p = at(d);
      show = false;
      return Math.hypot(p[0] - x, p[1] - y) < 40;
    },
    move(x, y) {
      to = nearTo(x, y);
    },
    next() {
      show = true;
      if (stage.isStill()) {
        d = to = total;
        word();
      }
      return stage.isOver ? 0 : 1000;
    },
    tick(dt) {
      let b = false;
      if (show) {
        to = Math.min(total, to + dt * 155);
        b = true;
        if (to >= total) show = false;
      }
      if (Math.abs(to - d) > 0.4) {
        const o = d;
        d += (to - d) * (1 - Math.exp(-dt * 16));
        b = true;
        const q = d / total;
        if (q > 0.42 && q < 0.93 && d > far + 9) {
          far = d;
          const p = at(d),
            a = rnd() * 6.28;
          out.push({
            x: p[0],
            y: p[1],
            vx: Math.cos(a) * 60,
            vy: Math.sin(a) * 60,
            t: 0,
            c: ["#f0c64a", "#ee9544", "#d95b43", "#8a6bb1"][out.length % 4],
          });
        }
        word();
      }
      out.forEach((o) => {
        if (o.t < 1) {
          o.t += dt / 1.2;
          o.x += o.vx * dt;
          o.y += o.vy * dt;
          o.vx *= 0.97;
          o.vy *= 0.97;
          b = true;
        }
      });
      return b;
    },
    draw() {
      const p = at(d),
        q = d / total,
        churn = q > 0.13 && q < 0.4 && !stage.isStill() ? Math.sin(stage.time * 9) * 0.012 : 0;
      stage.show(body, { sx: 1 + churn, sy: 1 - churn });
      out.forEach((o) => stage.disc(o.x, o.y, 5, o.c, { line: 1.6 }));
      const r = stage.mix(11, 6, stage.ease((q - 0.3) / 0.6));
      stage.disc(p[0], p[1], r + 2, q < 0.3 ? "#54985a" : q < 0.75 ? "#a5bd4d" : "#c89a62");
      if (d < 2 && !stage.isOver) {
        stage.line([p[0] + 26, p[1] + 6, p[0] + 18, p[1] + 2], 2.4);
        stage.line([p[0] + 26, p[1] - 6, p[0] + 18, p[1] - 3], 2.4);
      }
    },
  };
};
