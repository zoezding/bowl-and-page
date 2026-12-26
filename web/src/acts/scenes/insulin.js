// Insulin. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const key = stage.part([
      7, 70, 13, 60, 22, 57, 30, 62, 33, 67.4, 57.6, 67.4, 57.6, 80, 50.6, 80, 50.6, 83, 43, 83, 43,
      76.6, 33, 76.6, 29, 84, 20, 87, 12, 82,
    ]),
    cell = "#8fbfe3",
    open = stage.spring(0, 50, 10),
    turn = stage.spring(0, 120, 12),
    rnd = stage.seeded(12),
    hx = Array.from({ length: 9 }, (_, i) => ({
      x: 30 + ((i * 53) % 130),
      y: 32 + ((i * 67) % 210),
      a: i,
      t: -1,
      tx: 268 + rnd() * 84,
      ty: 60 + rnd() * 160,
    }));
  let inn = false;
  const t = stage.toy({
    x: 86,
    y: 238,
    r: 40,
    drop: (q) => {
      if (Math.hypot(q.x + 48 - 218, q.y - 154) > 60) return false;
      q.fix(168, 158);
      stage.say(spoken[1]);
      stage.later(
        () => {
          turn.to = 1;
          stage.later(
            () => {
              open.to = 1;
              inn = true;
              stage.wake();
              stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 2200);
            },
            stage.isStill() ? 0 : 380,
          );
        },
        stage.isStill() ? 0 : 350,
      );
      return true;
    },
  });
  return {
    next: () => (t.on ? 0 : stage.fly(t, 168, 158)),
    tick(dt) {
      let b = false;
      hx.forEach((h, i) => {
        if (inn && h.t < 1) {
          h.t = stage.isStill()
            ? 1
            : Math.min(1, Math.max(0, h.t < 0 ? -i * 0.16 : h.t) + dt * 0.8);
          if (h.w === undefined) h.w = i * 0.16;
          if (h.w > 0 && !stage.isStill()) {
            h.w -= dt;
            h.t = 0;
          }
          b = true;
        }
      });
      return b || (!stage.isStill() && !stage.isOver);
    },
    draw() {
      const g = stage.pen;
      stage.crayon(
        (p) => {
          p.moveTo(222, 40);
          p.bezierCurveTo(300, 2, 392, 44, 392, 140);
          p.bezierCurveTo(392, 232, 320, 276, 252, 262);
          p.bezierCurveTo(196, 252, 196, 200, 200, 150);
          p.bezierCurveTo(196, 96, 190, 62, 222, 40);
        },
        cell,
        [190, 10, 394, 270],
        { gap: 9, line: 4 },
      );
      stage.disc(338, 96, 26, "#5a7fc0");
      const w = 40 * (1 - open.x * 0.82);
      stage.crayon(
        (p) => {
          p.moveTo(202, 208);
          p.lineTo(202, 130);
          p.arc(230, 130, 28, Math.PI, 0);
          p.lineTo(258, 208);
          p.closePath();
        },
        "#2d3a4b",
        [202, 100, 258, 208],
        { line: 3.4 },
      );
      g.save();
      g.translate(258, 0);
      g.scale(1 - open.x * 0.84, 1);
      g.translate(-258, 0);
      stage.crayon(
        (p) => {
          p.moveTo(202, 208);
          p.lineTo(202, 130);
          p.arc(230, 130, 28, Math.PI, 0);
          p.lineTo(258, 208);
          p.closePath();
        },
        "#f0c64a",
        [202, 100, 258, 208],
        { line: 3.4 },
      );
      stage.disc(222, 152, 5.5, "#1e2b3a", { line: 1 });
      stage.line([222, 154, 222, 167], 5);
      g.restore();
      hx.forEach((h) => {
        const q = stage.ease(Math.max(0, h.t)),
          mx = 230,
          my = 158,
          u = q < 0.5 ? q * 2 : (q - 0.5) * 2,
          wob = h.t <= 0 && !stage.isStill() ? Math.sin(stage.time * 1.6 + h.a) * 4 : 0;
        const x = q < 0.5 ? stage.mix(h.x, mx, u) : stage.mix(mx, h.tx, u),
          y = (q < 0.5 ? stage.mix(h.y, my, u) : stage.mix(my, h.ty, u)) + wob;
        stage.hexagon(x, y, 13, "#fbf3e2", h.a + q * 4);
      });
      if (open.x < 0.6)
        stage.put(key, t.x, t.y, {
          s: 2.05,
          ax: 0.5,
          sy: 1 - Math.sin(turn.x * Math.PI) * 0.7,
          opacity: 1 - open.x * 1.8,
        });
    },
  };
};
