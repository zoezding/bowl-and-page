// Whole and refined grains. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const grain = stage.part([
      17, 60, 24, 36, 38, 24, 50, 22, 60, 32, 64, 52, 63, 72, 57, 90, 48, 100, 36, 103, 22, 98, 16,
      82,
    ]),
    bare = new Path2D(
      "M206 58C240 62 250 112 240 168C232 218 206 238 180 232C152 224 146 176 154 128C162 84 180 56 206 58Z",
    ),
    f = [],
    back = [];
  let p = 0,
    show = false,
    end = 0;
  const germ = { x: 164, y: 196, vx: 0, vy: 0, off: false },
    rnd = stage.seeded(7);
  const chip = (x, y) =>
    f.push({
      x,
      y,
      vx: (rnd() - 0.5) * 190,
      vy: -70 - rnd() * 110,
      a: rnd() * 6,
      w: rnd() * 9 - 4,
    });
  const rub = (x, y, d) => {
    if (Math.hypot((x - 198) / 1, (y - 146) / 1.5) > 74) return;
    p = Math.min(1, p + d / 760);
    if (f.length < 46 && rnd() < d / 24) chip(x, y);
    if (p > 0.15 && p < 0.6) stage.say(spoken[1]);
    if (p > 0.62 && !germ.off) {
      germ.off = true;
      germ.vx = -90;
      germ.vy = -170;
      stage.say(spoken[2]);
    }
    if (p >= 1 && !end) {
      end = 0.01;
      stage.say(spoken[3]);
    }
  };
  return {
    grip: (x, y) => Math.hypot(x - 198, (y - 146) / 1.5) < 80,
    hot: () => true,
    down: () => true,
    move: (x, y, dx, dy) => rub(x, y, Math.hypot(dx, dy)),
    next() {
      show = true;
      if (stage.isStill()) {
        p = 1;
        germ.off = true;
        germ.y = 262;
        end = 3;
        for (let i = 0; i < 7; i++) back.push([190 + Math.sin(i * 2.3) * 24, 92 + i * 19]);
        stage.done(spoken[4]);
      }
      return p >= 1 ? 2400 : 1200;
    },
    tick(dt) {
      let b = false;
      if (show && p < 1) {
        const q = stage.time * 9;
        rub(198 + Math.sin(q) * 34, 146 + Math.cos(q * 0.7) * 70, 13);
        b = true;
      }
      [...f, ...(germ.off ? [germ] : [])].forEach((c) => {
        if (c.y > 262) {
          c.y = 262;
          c.vx = c.vy = c.w = 0;
          return;
        }
        c.vy += 620 * dt;
        c.x += c.vx * dt;
        c.y += c.vy * dt;
        c.a = (c.a || 0) + (c.w || 0) * dt;
        b = true;
      });
      if (end && end < 2) {
        end += dt * 0.7;
        b = true;
        if (end >= 1.2 && !back.length)
          for (let i = 0; i < 7; i++) back.push([190 + Math.sin(i * 2.3) * 24, 92 + i * 19]);
        if (end >= 2) stage.done(spoken[4]);
      }
      return b;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(198, 258, 58);
      stage.crayon(bare, "#f3ead6", [146, 56, 250, 236], { gap: 7, line: 3.8 });
      stage.line([204, 92, 206, 150, 201, 196], 2.4);
      if (p < 1) {
        g.save();
        g.globalAlpha = 1 - stage.ease((p - 0.1) / 0.9);
        stage.put(grain, 198, 146, { s: 2.24 });
        g.restore();
      }
      back.forEach(([x, y], i) => {
        const o = stage.clamp((end - 1.2) * 8 - i * 0.5, 0, 1);
        if (o)
          stage.disc(
            stage.mix(370, x, stage.ease(o)),
            stage.mix(30, y, stage.ease(o)),
            5.5,
            i % 2 ? "#d95b43" : "#8a6bb1",
            { line: 1.6 },
          );
      });
      f.forEach((c) => {
        g.save();
        g.translate(c.x, c.y);
        g.rotate(c.a);
        stage.crayon((q) => q.ellipse(0, 0, 9, 4.5, 0, 0, 7), "#a87650", [-9, -5, 9, 5], {
          gap: 4,
          line: 1.8,
        });
        g.restore();
      });
      if (germ.off) stage.disc(germ.x, germ.y - 14, 17, "#f0c64a");
    },
  };
};
