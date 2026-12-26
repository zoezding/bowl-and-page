// Link or cause. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const berry = stage.part([
      7, 80, 9, 70, 12, 52, 22, 47, 22, 38, 33, 31, 37, 34, 34, 46, 36, 54, 36, 62, 46, 69, 48, 78,
      42, 86, 30, 88.6, 18, 90,
    ]),
    bulb = stage.part([
      74.4, 48, 78, 34, 92, 30, 104, 34, 112.6, 48, 108, 62, 102.6, 68, 102.6, 81, 84, 81, 84, 68,
      80.6, 61,
    ]),
    d = stage.spring(0, 90, 11),
    on = stage.spring(0, 60, 11),
    T = [
      [written[0], 128],
      [written[1], 218],
      [written[2], 322],
    ];
  let hand = 0,
    met = false,
    open = 0;
  const word = () => {
    if (d.to > 0.8 && !met) {
      met = true;
      stage.say(spoken[1]);
      stage.later(
        () => {
          open = 1;
          stage.wake();
          stage.say(spoken[2]);
        },
        stage.isStill() ? 0 : 1700,
      );
      stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 4300);
    }
    on.to = d.to > 0.6 ? 1 : 0;
  };
  const o3 = stage.spring(0, 50, 10);
  return {
    hot: (x, y) => x < 110,
    down: () => true,
    move(x, y, dx, dy) {
      d.to = stage.clamp(d.to + dy / 80, 0, 1);
      word();
    },
    up() {
      d.to = d.to > 0.4 || met ? 1 : 0;
      word();
    },
    next() {
      d.to = 1;
      word();
      return stage.isOver ? 0 : 1400;
    },
    tick() {
      o3.to = open;
    },
    draw() {
      const g = stage.pen,
        y = 40 + d.x * 44,
        bx = 332;
      if (on.x > 0.02) {
        const r = g.createRadialGradient(bx, 70, 8, bx, 70, 110);
        r.addColorStop(0, "rgba(240,198,74," + 0.85 * stage.clamp(on.x, 0, 1) + ")");
        r.addColorStop(1, "rgba(240,198,74,0)");
        g.fillStyle = r;
        g.fillRect(200, 0, 200, 190);
      }
      stage.line([14, y, 272, y - d.x * 6, 304, 40], 5);
      stage.line([14, y, 272, y - d.x * 6], 2, "#c9d0d6");
      stage.put(bulb, bx, 72, { s: 1.95 });
      if (on.x > 0.2)
        for (let i = 0; i < 9; i++) {
          const q = (i / 9) * 6.283;
          stage.line(
            [
              bx + Math.cos(q) * 66,
              66 + Math.sin(q) * 60,
              bx + Math.cos(q) * (66 + 13 * on.x),
              66 + Math.sin(q) * (60 + 12 * on.x),
            ],
            3.2,
          );
        }
      stage.line([54, y, 54, y + 26], 3);
      stage.put(berry, 54, y + 78, { s: 1.75 });
      T.forEach(([t, x], i) => {
        const o = stage.clamp(o3.x * 1.6 - i * 0.25, 0, 1),
          ty = 214 + (i % 2) * 32;
        if (o > 0) {
          g.save();
          g.globalAlpha = o;
          stage.line(
            [Math.min(x, 268), y - ((Math.min(x, 268) - 14) / 258) * d.x * 6, x, ty - 12],
            2.4,
          );
          g.restore();
          stage.label(t, x, ty, { opacity: o, size: 16 });
        }
      });
      if (o3.x < 0.5 && !met) {
        stage.line([98, y + 62, 98, y + 92], 3);
        stage.line([91, y + 84, 98, y + 93, 105, y + 84], 3);
      }
    },
  };
};
