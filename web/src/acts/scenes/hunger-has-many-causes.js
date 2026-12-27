// Hunger has many causes. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const P = [
      [stage.part([20, 15, 38, 15, 40, 36, 53, 41, 50, 48, 40, 52, 22, 45]), spoken[1], 37, 33],
      [stage.part([49, 15, 82, 50.4]), spoken[2], 65, 34],
      [stage.part([84, 24, 109, 63]), spoken[3], 96, 43],
    ],
    bowl = stage.part([23, 62, 98, 112]),
    j = P.map(() => stage.spring(0, 180, 6)),
    hit = {},
    full = stage.spring(0, 40, 9);
  const go = (i) => {
    if (hit.end) return;
    j[i].v += 9;
    stage.say(P[i][1]);
    hit[i] = 1;
    if (Object.keys(hit).length === 3) {
      hit.end = 1;
      stage.later(
        () => {
          full.to = 1;
          stage.sparks(200, 172, 60, 12);
          stage.done(spoken[4]);
        },
        stage.isStill() ? 0 : 2200,
      );
    }
  };
  return {
    tap(x, y) {
      P.forEach((p, i) => {
        const [a, b] = stage.placeOf(p[2], p[3]);
        if (Math.hypot(a - x, b - y) < 46) go(i);
      });
    },
    next() {
      const i = P.findIndex((p, v) => !hit[v]);
      if (i < 0) return 2600;
      go(i);
      return 2100;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(200, 252, 74);
      if (full.x > 0.02) {
        g.save();
        g.beginPath();
        g.rect(0, 0, 400, 184);
        g.clip();
        stage.crayon(
          (p) => {
            const y = 186 - full.x * 34;
            p.moveTo(136, 190);
            for (let i = 0; i < 6; i++)
              p.arc(148 + i * 21, y + Math.abs(i - 2.5) * 5, 15, Math.PI, 0);
            p.lineTo(264, 190);
            p.closePath();
          },
          "#ffffff",
          [130, 130, 270, 190],
          { line: 3.2 },
        );
        g.restore();
      }
      g.save();
      if (full.x > 0.02) {
        g.beginPath();
        g.rect(0, 176, 400, 110);
        g.clip();
      }
      stage.show(bowl);
      g.restore();
      if (full.x <= 0.02) stage.show(bowl);
      P.forEach((p, i) =>
        stage.show(p[0], {
          r: i === 1 ? Math.sin(j[1].x * 3) * 0.12 : Math.sin(j[i].x) * 0.22,
          dy: i === 2 ? j[2].x * 6 : 0,
        }),
      );
    },
  };
};
