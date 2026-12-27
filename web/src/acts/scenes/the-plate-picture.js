// The plate picture. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = { water: "glass-of-water" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const plate = stage.part([20, 18, 102, 101]),
    pie = (a, b) => {
      const l = [60, 60];
      for (let i = 0; i <= 20; i++) {
        const q = a + ((b - a) * i) / 20;
        l.push(59.6 + Math.cos(q) * 32.4, 60 + Math.sin(q) * 32.6);
      }
      return stage.part(l);
    },
    veg = pie(Math.PI / 2, Math.PI * 1.5),
    grain = pie(-Math.PI / 2, 0),
    prot = pie(0, Math.PI / 2),
    fork = stage.part([11, 36, 20.5, 87]),
    knife = stage.part([101, 36, 110, 88]),
    X = 134,
    Y = 142,
    s = 2.2,
    seat = (p) => [
      X + ((p.box[0] + p.box[2]) / 2 - 60) * s,
      Y + ((p.box[1] + p.box[3]) / 2 - 60) * s,
    ],
    glass = stage.spring(0);
  let n = 0;
  const add = (p, x, y, t, r) =>
    stage.toy({
      x,
      y,
      r: 36,
      p,
      t,
      tilt: stage.spring(r),
      o: stage.spring(1),
      drop: (q) => {
        const [sx, sy] = seat(p);
        if (Math.hypot(q.x - sx, q.y - sy) > 62) return false;
        q.fix(sx, sy);
        q.tilt.to = 0;
        stage.sparks(sx, sy, 34);
        stage.say(t);
        if (++n === 3) {
          glass.to = 1;
          stage.done(spoken[4]);
        }
        return true;
      },
    });
  const toys = [
    add(veg, 318, 84, spoken[1], 0.3),
    add(grain, 292, 212, spoken[2], -0.35),
    add(prot, 362, 190, spoken[3], 0.4),
  ];
  return {
    draw() {
      const g = stage.pen;
      stage.shadow(X, 248, 92);
      stage.put(fork, 22, Y + 4, { s: 2.1 });
      stage.put(knife, 240, Y + 4, { s: 2.1, opacity: 1 });
      stage.crayon(
        (p) => p.ellipse(X, Y, 88, 86, 0, 0, 7),
        "#eef0f2",
        [X - 88, Y - 86, X + 88, Y + 86],
        { line: 3.8 },
      );
      g.save();
      g.setLineDash([7, 7]);
      g.lineWidth = 2.2;
      g.strokeStyle = "#8f959c";
      g.beginPath();
      g.ellipse(X, Y, 68, 68, 0, 0, 7);
      g.moveTo(X, Y - 68);
      g.lineTo(X, Y + 68);
      g.moveTo(X, Y);
      g.lineTo(X + 68, Y);
      g.stroke();
      g.restore();
      toys
        .filter((t) => t.on)
        .concat(toys.filter((t) => !t.on))
        .forEach((t) =>
          stage.put(t.p, t.x, t.y, {
            s,
            r: t.tilt.x * (1 - t.grow),
            sx: 1 + t.grow * 0.06,
            sy: 1 + t.grow * 0.06,
          }),
        );
      if (glass.x > 0.01) stage.food("water", 344, 142 + (1 - glass.x) * 180, 104);
    },
    next: inTurn(stage, toys, (t) => seat(t.p)),
  };
};
