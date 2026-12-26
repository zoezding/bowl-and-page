// Patterns over superfoods. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const nine = stage.part([22, 21.5, 97, 98]),
    big = Object.assign(stage.part([22, 21.5, 97, 98]), { fine: 3 }),
    z = stage.spring(0, 40, 11);
  let hint = 0;
  const word = () => {
    if (z.to > 0.92) {
      if (!hint) {
        hint = 1;
        stage.later(() => stage.done(spoken[2]), stage.isStill() ? 0 : 1300);
      }
    } else if (z.to > 0.35) stage.say(spoken[1]);
  };
  return {
    grip: (x) => x > 100 && x < 300,
    hot: () => true,
    down: () => true,
    move(x, y, dx, dy) {
      z.to = stage.clamp(z.to + dy / 190, 0, 1);
      word();
    },
    next() {
      z.to = z.to < 0.4 ? 0.5 : 1;
      word();
      return 1700;
    },
    draw() {
      const g = stage.pen,
        s = Math.exp(stage.mix(Math.log(10.5), Math.log(0.62), z.x)),
        w = 75 * s,
        h = 76.5 * s,
        nx = Math.ceil(200 / (w + 5 * s)) + 1,
        ny = Math.ceil(140 / (h + 5 * s)) + 1;
      stage.cut(nine);
      for (let i = -Math.min(nx, 5); i <= Math.min(nx, 5); i++)
        for (let j = -Math.min(ny, 4); j <= Math.min(ny, 4); j++) {
          if (z.x < 0.3 && (i || j)) continue;
          const o = i || j ? stage.clamp((z.x - 0.42) * 3.4 - Math.hypot(i, j) * 0.1, 0, 1) : 1;
          if (o <= 0) continue;
          stage.put(
            z.x < 0.45 && !i && !j ? big : nine,
            200 + i * (w + 6 * s) + 0.5 * s,
            140 + j * (h + 6 * s) + 0.2 * s,
            { s, opacity: o, sx: (i + j) % 2 ? -1 : 1 },
          );
        }
      if (z.x > 0.5) {
        g.save();
        g.globalAlpha = stage.clamp((z.x - 0.5) * 3, 0, 1);
        g.strokeStyle = "#d95b43";
        g.lineWidth = 3.4;
        g.beginPath();
        g.arc(200, 140, Math.max(12, 15 * s), 0, 7);
        g.stroke();
        g.restore();
      }
    },
  };
};
