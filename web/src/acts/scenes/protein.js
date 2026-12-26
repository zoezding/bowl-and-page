// Protein. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const C = [
      [80, 22],
      [54.5, 33],
      [65, 37.5],
      [76, 33.5],
      [42.5, 39],
      [44, 52],
      [56, 56],
      [68, 50.5],
      [79, 52.5],
      [84, 64],
      [62.5, 67],
      [74, 72],
      [52.5, 74],
    ],
    B = C.map((c) => stage.part([c[0], c[1], 7.1])),
    shell = stage.part([31, 75, 89, 112]);
  const man = [
      [0, -92],
      [0, -62],
      [-24, -50],
      [24, -50],
      [-44, -32],
      [44, -34],
      [-56, -8],
      [60, -58],
      [0, -34],
      [0, -6],
      [-16, 22],
      [18, 22],
      [-24, 50],
    ],
    xs = C.map((c, i) => [
      stage.spring(stage.placeOf(c[0], c[1])[0], 46, 9),
      stage.spring(stage.placeOf(c[0], c[1])[1], 46, 9),
    ]),
    extra = stage.spring(0),
    sh = stage.spring(0, 40, 11);
  let st = 0;
  const go = () => {
    if (st === 0) {
      st = 1;
      sh.to = 1;
      xs.forEach(([x, y], i) => {
        x.to = 44 + ((i * 131) % 316);
        y.to = 40 + ((i * 83) % 190);
      });
      stage.say(spoken[1]);
      return 1700;
    }
    if (st === 1) {
      st = 2;
      xs.forEach(([x, y], i) => {
        x.to = 200 + man[i][0] * 1.25;
        y.to = 150 + man[i][1] * 1.25;
      });
      extra.to = 1;
      stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 900);
      return 1500;
    }
    return 0;
  };
  return {
    tap: go,
    next: go,
    tick: () => st === 1 && !stage.isStill(),
    draw() {
      const drift = st === 1 ? 5 : 0,
        P = xs.map(([x, y], i) => [
          x.x + Math.sin(stage.time * 1.1 + i) * drift,
          y.x + Math.cos(stage.time * 0.9 + i * 2) * drift,
        ]);
      if (sh.x < 0.99) stage.show(shell, { dy: sh.x * 150, r: sh.x * 0.5 });
      if (extra.x > 0.05) {
        stage.pen.save();
        stage.pen.globalAlpha = stage.clamp(extra.x, 0, 1);
        [
          [0, 1],
          [1, 2],
          [1, 3],
          [2, 4],
          [3, 5],
          [4, 6],
          [5, 7],
          [1, 8],
          [8, 9],
          [9, 10],
          [9, 11],
          [10, 12],
        ].forEach(([a, b]) => stage.line([...P[a], ...P[b]], 4));
        stage.shadow(200, 254, 50);
        stage.disc(200 + 28 * 1.25, 150 + 50 * 1.25, 14, "#7fb3dc");
        stage.line([...P[11], 235, 212], 4);
        stage.pen.restore();
      }
      B.forEach((b, i) =>
        stage.put(b, P[i][0], P[i][1], { s: i === 0 && st === 2 ? 2.1 + extra.x * 1 : 2.1 }),
      );
      if (st === 2 && extra.x > 0.8) {
        stage.disc(P[0][0] - 6, P[0][1] - 2, 1.8, "#1e2b3a", { line: 1 });
        stage.disc(P[0][0] + 6, P[0][1] - 2, 1.8, "#1e2b3a", { line: 1 });
      }
    },
  };
};
