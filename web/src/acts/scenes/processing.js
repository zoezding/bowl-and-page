// Processing. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const pod = stage.part([
      11, 47, 30, 33, 50, 27, 68, 27, 74, 23, 82, 22, 83, 28, 74, 30, 71, 38, 60, 48, 45, 55.4, 26,
      56.6, 12, 50,
    ]),
    can = stage.part([
      50, 62, 58, 56, 74, 53, 88, 56, 90.5, 62, 101.6, 65, 102, 104, 90, 106, 52, 102,
    ]),
    lid = stage.part([
      90, 60, 89.6, 48, 98, 32, 107, 25, 112.4, 28, 112, 40, 104, 56, 97, 65.6, 92, 64,
    ]),
    src = [
      [28, 45],
      [39, 43],
      [48, 41.5],
      [58, 39],
    ],
    peas = src.map((p) => ({ p, t: 0, b: 0 })),
    shut = stage.spring(0, 50, 10),
    bob = stage.spring(0, 160, 7),
    at = (x, y) => [150 + (x - 47) * 2.3, 72 + (y - 40) * 2.3];
  let n = 0;
  const go = () => {
    if (n >= 4) return 0;
    peas[n].t = 0.01;
    bob.v = 5;
    n++;
    stage.say([spoken[1], spoken[2], spoken[3], spoken[4]][n - 1]);
    if (n === 4)
      stage.later(
        () => {
          shut.to = 1;
          stage.done(spoken[5]);
        },
        stage.isStill() ? 0 : 1700,
      );
    return 1500;
  };
  return {
    tap: go,
    next: go,
    tick(dt) {
      let b = false;
      peas.forEach((p) => {
        if (p.t && p.t < 1) {
          p.t = stage.isStill() ? 1 : Math.min(1, p.t + dt / 0.85);
          b = true;
        }
      });
      return b;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(270, 262, 64);
      stage.put(lid, 326 - shut.x * 56, 118 + shut.x * 16, { s: 2.2, r: -shut.x * 1.32, sy: 1 });
      stage.put(can, 270, 258, { s: 2.2, ay: 1 });
      g.save();
      g.translate(150, 72);
      g.rotate(Math.sin(bob.x) * 0.06);
      g.translate(-150, -72);
      stage.put(pod, 150, 72, { s: 2.3 });
      peas.forEach((p) => {
        if (p.t) {
          const [x, y] = at(...p.p);
          stage.disc(x, y, 12.5, "#3c6b45", { line: 2 });
        }
      });
      g.restore();
      peas.forEach((p, i) => {
        if (p.t && p.t < 1) {
          const [x, y] = at(...p.p),
            q = p.t,
            tx = 250 + i * 12;
          stage.disc(
            stage.mix(x, tx, q),
            stage.mix(y, 166, q) - Math.sin(q * Math.PI) * 60,
            12.5,
            "#7fb35a",
            { line: 2.6 },
          );
        }
      });
      if (shut.x > 0.05) {
        g.save();
        g.globalAlpha = stage.clamp(shut.x, 0, 1);
        stage.line([150, 206, 214, 206], 2.4);
        g.restore();
        stage.label(written[0], 88, 206, { opacity: shut.x, size: 16 });
      }
    },
  };
};
