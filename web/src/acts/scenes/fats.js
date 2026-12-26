// Fats. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const avo = stage.part([20, 12, 86, 105]),
    sq = stage.spring(0, 200, 9),
    ring = [],
    N = 14;
  let n = 0;
  const press = () => {
    if (n >= N) return 0;
    sq.v = -7;
    for (let i = 0; i < 5 && n < N; i++, n++) {
      const q = (n / N) * 6.283 - 1.57;
      ring.push({ x: stage.spring(96, 40, 9), y: stage.spring(150, 40, 9), q });
      const o = ring[ring.length - 1];
      stage.later(
        () => {
          o.x.to = 292 + Math.cos(q) * 74;
          o.y.to = 142 + Math.sin(q) * 74;
          stage.wake();
        },
        stage.isStill() ? 0 : i * 90,
      );
    }
    stage.say(n < N ? spoken[1] : spoken[2]);
    if (n >= N) stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 1100);
    return 1100;
  };
  return {
    tap: press,
    next: press,
    draw() {
      const g = stage.pen;
      stage.shadow(98, 254, 56);
      stage.put(avo, 98, 250, { s: 2.2, ay: 1, sx: 1 - sq.x * 0.1, sy: 1 + sq.x * 0.12 });
      g.save();
      g.globalAlpha = stage.clamp(n / N, 0.25, 1);
      stage.crayon((p) => p.ellipse(292, 142, 62, 62, 0, 0, 7), "#bcd8ee", [230, 80, 354, 204], {
        gap: 9,
        line: 0,
      });
      stage.disc(300, 150, 21, "#5a7fc0");
      g.restore();
      ring.forEach((o) => {
        const x = o.x.x,
          y = o.y.x;
        g.save();
        g.translate(x, y);
        g.rotate(o.q - 1.57);
        stage.crayon(
          (p) => {
            p.moveTo(0, -17);
            p.bezierCurveTo(8, -5, 13, 2, 10, 9);
            p.bezierCurveTo(6, 17, -6, 17, -10, 9);
            p.bezierCurveTo(-13, 2, -8, -5, 0, -17);
          },
          "#f0c64a",
          [-13, -17, 13, 16],
          { gap: 5, line: 2.4 },
        );
        g.restore();
      });
    },
  };
};
