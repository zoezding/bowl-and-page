// Moving after a meal. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const shoe = stage.part([
      24, 60, 25, 43, 34, 44.5, 46, 41, 52, 46, 58, 54, 70, 62, 84, 64, 98, 67, 104, 80, 106.4, 88,
      102, 96, 24, 96.6, 19, 86, 23, 83,
    ]),
    d = stage.spring(0, 26, 8.5),
    lift = stage.spring(0, 90, 10),
    hx = Array.from({ length: 11 }, (_, i) => ({
      u: 178 + i * 96,
      y: 196 + Math.sin(i * 2.3) * 13,
      got: 0,
    }));
  let steps = 0;
  const go = () => {
    if (d.to > 1080) return 0;
    d.to += 190;
    lift.v = 6.5;
    steps++;
    if (steps === 1) stage.say(spoken[1]);
    if (steps === 3) stage.say(spoken[2]);
    if (steps === 6) stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 900);
    return 900;
  };
  let pull = 0;
  return {
    side: true,
    tap: go,
    hot: () => true,
    down: () => {
      pull = 0;
      return true;
    },
    move(x, y, dx) {
      pull += dx;
      if (pull > 60) {
        pull = 0;
        go();
      }
    },
    up(z, m) {
      if (m < 8) go();
    },
    next: go,
    tick(dt) {
      let b = false;
      hx.forEach((h) => {
        if (!h.got && h.u - d.x < 196) h.got = 0.01;
        if (h.got && h.got < 1) {
          h.got = Math.min(1, h.got + dt / 0.45);
          b = true;
        }
      });
      return b;
    },
    draw() {
      const g = stage.pen,
        y = 226,
        up = Math.max(0, lift.x) * 34;
      stage.line([0, y + 4, 400, y + 4], 3.4);
      for (let i = 0; i < 16; i++) {
        const x = ((((i * 88 - d.x) % 1408) + 1408) % 1408) - 60;
        stage.line([x, y + 18 + (i % 3) * 9, x + 26, y + 18 + (i % 3) * 9], 2.4, "#8f959c");
      }
      hx.forEach((h) => {
        const q = stage.ease(h.got),
          x = stage.mix(h.u - d.x, 150, q),
          yy = stage.mix(h.y, 158 - up, q);
        if (h.got < 1 && x < 430) stage.hexagon(x, yy, 13 * (1 - q * 0.7), "#fbf3e2", h.u);
      });
      const n = hx.filter((h) => h.got >= 1).length;
      stage.shadow(134, y + 6, 84 - up * 0.5);
      stage.put(shoe, 134, y - up, {
        s: 1.9,
        ay: 1,
        r: -Math.max(-0.2, lift.v * 0.035) - (up > 1 ? 0.05 : 0),
      });
      if (n) {
        g.save();
        g.globalAlpha = Math.min(0.85, n * 0.1);
        for (let i = 0; i < 3; i++)
          stage.line(
            [
              118 + i * 16,
              66 - up - (stage.isStill() ? 0 : (stage.time * 12 + i * 9) % 12),
              122 + i * 16,
              58 - up - (stage.isStill() ? 0 : (stage.time * 12 + i * 9) % 12),
              116 + i * 16,
              50 - up - (stage.isStill() ? 0 : (stage.time * 12 + i * 9) % 12),
            ],
            3,
            "#d95b43",
          );
        g.restore();
      }
    },
  };
};
