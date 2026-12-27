// Carbs become glucose. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const toast = stage.part([
      8, 34, 28, 26, 66, 26, 68.5, 33, 67.4, 44, 76, 44, 76, 52, 69.5, 56, 71, 63, 63, 70, 70, 74,
      70, 80, 67, 84, 69, 92, 66, 96, 14, 96, 16, 60, 9, 50,
    ]),
    bits = [],
    rnd = stage.seeded(9);
  let p = 0,
    show = false,
    level = 0,
    peak = 0,
    done = 0;
  const rub = (x, y, d) => {
    if (x > 250 || p >= 1) return;
    p = Math.min(1, p + d / 900);
    if (rnd() < d / 20)
      bits.push({
        x: stage.mix(212, 46, p) + rnd() * 14,
        y: 40 + rnd() * 110,
        vx: 30 + rnd() * 60,
        vy: -30,
        r: 7 + rnd() * 5,
        a: rnd() * 6,
        s: 0,
      });
    if (p > 0.1) stage.say(spoken[1]);
    if (p > 0.55) stage.say(spoken[2]);
  };
  return {
    hot: (x) => x < 236,
    down: () => true,
    move: (x, y, dx, dy) => rub(x, y, Math.hypot(dx, dy)),
    next() {
      show = true;
      if (stage.isStill()) {
        p = 1;
        stage.done(spoken[3]);
      }
      return stage.isOver ? 0 : 1000;
    },
    tick(dt) {
      let b = false;
      if (show && p < 1) {
        rub(120 + Math.sin(stage.time * 13) * 40, 90, 15);
        b = true;
      }
      let into = 0;
      bits.forEach((o) => {
        if (o.s === 2) return;
        b = true;
        const top = 236 - level * 34;
        if (o.s === 0) {
          o.vy += 420 * dt;
          o.x += o.vx * dt;
          o.y += o.vy * dt;
          o.a += dt * 3;
          if (o.y > top) {
            o.s = 1;
            o.y = top + rnd() * 16;
            into++;
          }
        } else {
          o.x += (50 + o.r * 6) * dt;
          o.y = Math.max(o.y, top + 6) + Math.sin(stage.time * 4 + o.a) * 0.4;
          if (o.x > 420) o.s = 2;
        }
      });
      level = Math.min(1, level + into * 0.06);
      if (level > 0.002 && p >= 1 && !bits.some((o) => o.s === 0)) {
        level = Math.max(0, level - dt * 0.22);
        b = true;
      }
      if (p >= 1 && !stage.isOver && (done += dt) > 1.6) stage.done(spoken[3]);
      return b || (p >= 1 && !stage.isOver);
    },
    draw() {
      const g = stage.pen,
        top = 236 - level * 34,
        w = new Path2D();
      g.save();
      g.beginPath();
      g.rect(0, 0, 226 - p * 200, 280);
      g.clip();
      stage.put(toast, 122, 116, { s: 2.3 });
      g.restore();
      w.moveTo(-10, 300);
      for (let x = -10; x <= 410; x += 14)
        w.lineTo(x, top + Math.sin(x * 0.03 + stage.time * 3) * 3);
      w.lineTo(410, 300);
      w.closePath();
      bits.filter((o) => o.s === 0).forEach((o) => stage.hexagon(o.x, o.y, o.r, "#ee9544", o.a));
      g.save();
      g.globalAlpha = 0.93;
      stage.crayon(w, "#d9776a", [0, top - 6, 400, 290], { gap: 8, line: 3.2 });
      g.restore();
      bits.filter((o) => o.s === 1).forEach((o) => stage.hexagon(o.x, o.y, o.r, "#fbf3e2", o.a));
      stage.text(written[0], 366, 266, 15, { colour: "#fffdf8" });
    },
  };
};
