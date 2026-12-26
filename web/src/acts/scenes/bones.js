// Bones. The words are in `content/sections/`, under `animation`.

export const foods = { milk: "milk" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const bone = stage.part(
      [84, 44.6, 11.4],
      [90.6, 56.6, 10.6],
      [28.6, 77.4, 11.4],
      [35.4, 89.4, 10.8],
      [34, 70, 76, 47.5, 90, 62, 44, 85],
    ),
    sun = stage.spring(0, 60, 12),
    bits = [],
    rnd = stage.seeded(21),
    holes = [
      [128, 196],
      [150, 184],
      [174, 172],
      [200, 160],
      [222, 148],
      [246, 136],
      [270, 126],
      [288, 150],
      [104, 214],
      [96, 184],
    ],
    inn = [];
  let t0 = 0,
    made = 0;
  const word = () => {
    if (sun.to > 0.6) stage.say(spoken[1]);
  };
  return {
    grip: (x) => x > 216,
    hot: (x) => true,
    down: () => true,
    move(x, y, dx, dy) {
      sun.to = stage.clamp(sun.to - dy / 110, 0, 1);
      word();
    },
    next() {
      sun.to = 1;
      word();
      return stage.isOver ? 0 : 1500;
    },
    tick(dt) {
      if (stage.isStill()) {
        if (sun.to > 0.6) {
          while (inn.length < 10) inn.push(1);
          stage.done(spoken[2]);
        }
        return false;
      }
      t0 += dt;
      if (t0 > 0.3 && inn.length < 10 && bits.filter((b) => !b.dead).length < 12) {
        t0 = 0;
        bits.push({ x: 118 + rnd() * 160, y: -8, vx: 0, vy: 70, s: 0, i: -1 });
      }
      bits.forEach((b) => {
        if (b.dead) return;
        b.x += b.vx * dt;
        b.y += b.vy * dt;
        const top = 214 - (b.x - 90) * 0.47 - 26;
        if (b.s === 0) {
          b.vy += 240 * dt;
          if (b.y > top) {
            if (sun.x > 0.6 && made < 10) {
              b.s = 1;
              b.i = made++;
            } else {
              b.s = 2;
              b.vy = -90 - rnd() * 60;
              b.vx = -60 - rnd() * 90;
            }
          }
        } else if (b.s === 1) {
          const h = holes[b.i];
          b.x += (h[0] - b.x) * 6 * dt;
          b.y += (h[1] - b.y) * 6 * dt;
          b.vx = b.vy = 0;
          if (Math.hypot(h[0] - b.x, h[1] - b.y) < 2.5) {
            b.dead = true;
            inn.push(b.i);
            if (inn.length === 10) {
              stage.sparks(196, 160, 92, 16);
              stage.done(spoken[2]);
            }
          }
        } else {
          b.vy += 420 * dt;
          if (b.y > 290) b.dead = true;
        }
      });
      return !stage.isOver || bits.some((b) => !b.dead);
    },
    draw() {
      const g = stage.pen,
        sy = stage.mix(306, 70, sun.x);
      g.save();
      g.globalAlpha = 0.55 * sun.x;
      const r = g.createRadialGradient(316, sy, 10, 316, sy, 190);
      r.addColorStop(0, "#f7dc84");
      r.addColorStop(1, "rgba(247,220,132,0)");
      g.fillStyle = r;
      g.fillRect(0, 0, 400, 280);
      g.restore();
      for (let i = 0; i < 12; i++) {
        const q = (i / 12) * 6.283 + (stage.isStill() ? 0 : stage.time * 0.15);
        stage.line(
          [
            316 + Math.cos(q) * 54,
            sy + Math.sin(q) * 54,
            316 + Math.cos(q) * 68,
            sy + Math.sin(q) * 68,
          ],
          4,
        );
      }
      stage.disc(316, sy, 42, "#f0c64a", { line: 4, gap: 9 });
      stage.shadow(180, 258, 92);
      stage.put(bone, 192, 166, { s: 2.35 });
      holes.forEach(([x, y], i) => {
        const full = inn.includes(i) || (stage.isStill() && inn.length);
        stage.disc(x, y, 6.4, full ? "#dfe6ee" : "#9aa3ad", { line: full ? 1.4 : 2 });
      });
      bits.forEach((b) => {
        if (!b.dead) stage.box(b.x - 6, b.y - 6, 12, 12, "#cfe0ef", { line: 2, gap: 5 });
      });
      stage.food("milk", 60, 60, 92);
      stage.text(written[0], 60, 118, 15);
    },
  };
};
