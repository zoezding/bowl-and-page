// Taking a dish apart. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const L = [
      [stage.part([26, 7, 96, 40]), 0, written[0]],
      [stage.part([24, 41, 96, 59]), 1, written[1]],
      [stage.part([24, 57, 96, 74]), 2, written[1]],
      [stage.part([26, 74, 94, 95.5]), 3, written[2]],
      [stage.part([28, 92.5, 93, 113]), 4, written[0]],
    ],
    a = stage.spring(0, 90, 12);
  let seen = 0;
  const shut = [58, 40, 28, 16, 0],
    open = [48, 95, 134, 176, 226],
    base = 190;
  const step = () => {
    if (a.to > 0.9 && !seen) {
      seen = 1;
      stage.later(() => stage.done(spoken[1]), stage.isStill() ? 0 : 500);
    }
  };
  return {
    grip: (x) => x > 50 && x < 236,
    hot: () => true,
    down: () => true,
    move(x, y, dx, dy) {
      a.to = stage.clamp(a.to + (Math.abs(dy) * Math.sign((y - 140) * dy)) / 110, 0, 1);
    },
    up(z, m) {
      if (m < 6) a.to = a.to > 0.5 ? 0 : 1;
      a.to = a.to > 0.35 ? 1 : 0;
      step();
    },
    next() {
      a.to = 1;
      step();
      return 1500;
    },
    draw() {
      stage.shadow(150, 262, 70 * (1.1 - a.x * 0.3));
      L.slice()
        .reverse()
        .forEach(([p, i, t]) => {
          const y = stage.mix(base - shut[i], open[i], a.x);
          stage.put(p, 150 + Math.sin(i * 2.4) * 5 * a.x, y, {
            s: 1.95,
            r: Math.sin(i * 1.7) * 0.03 * a.x,
          });
        });
      L.forEach(([, i, t]) => {
        const o = stage.clamp((a.x - 0.55) * 3 - i * 0.12, 0, 1);
        if (o > 0) {
          stage.line([222, open[i], 222 + 28 * o, open[i]], 2);
          stage.label(t, 312, open[i], { opacity: o });
        }
      });
    },
  };
};
