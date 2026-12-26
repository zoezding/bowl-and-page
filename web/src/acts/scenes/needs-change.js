// Needs change. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const P = [
      stage.part([10, 62, 38, 101]),
      stage.part([38, 30, 74, 101]),
      stage.part([73, 9, 113, 101]),
    ],
    need = [1, 2, 3],
    pop = stage.spring(1, 160, 9);
  let level = 0,
    got = 0,
    n = 0;
  const spot = [330, 70],
    toys = [];
  const more = () => {
    const t = stage.toy({
      x: 330 + (n % 2) * 6,
      y: 74,
      r: 30,
      n: n++,
      z: 1,
      drop: (q) => {
        if (Math.hypot(q.x - 158, q.y - 200) > 104) return false;
        q.fix(158, 214);
        q.gone = 1;
        got++;
        pop.v += 2.4;
        stage.sparks(158, 214, 34, 7);
        if (level === 2) {
          if (got >= 3) stage.done(spoken[5]);
          else {
            stage.say(spoken[4]);
            more();
          }
        } else if (got >= need[level]) {
          level++;
          got = 0;
          pop.x = 0.72;
          pop.v = 5;
          stage.say(level === 1 ? spoken[1] : spoken[3]);
          more();
        } else {
          stage.say(spoken[2]);
          more();
        }
        stage.wake();
        return true;
      },
    });
    toys.push(t);
    return t;
  };
  const drop = (x, y, s) => {
    const g = stage.pen;
    g.save();
    g.translate(x, y);
    g.scale(s, s);
    stage.crayon(
      (p) => {
        p.moveTo(0, -30);
        p.bezierCurveTo(9, -12, 21, -2, 21, 12);
        p.bezierCurveTo(21, 26, 10, 32, 0, 32);
        p.bezierCurveTo(-10, 32, -21, 26, -21, 12);
        p.bezierCurveTo(-21, -2, -9, -12, 0, -30);
      },
      "#7fb3dc",
      [-21, -30, 21, 32],
      { gap: 6, line: 3.2 },
    );
    g.restore();
  };
  more();
  return {
    next() {
      const t = toys.find((q) => !q.gone && !q.auto);
      return t ? stage.fly(t, 158, 200) : 900;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(158, 260, [36, 48, 58][level]);
      stage.put(P[level], 158, 262, { s: 2.45, ay: 1, sx: 2 - pop.x, sy: pop.x });
      for (let i = 0; i < need[level]; i++) {
        const full = i < got || stage.isOver;
        g.save();
        g.globalAlpha = full ? 1 : 0.4;
        drop(296 + i * 34, 214, 0.5);
        g.restore();
        if (full) stage.line([290 + i * 34, 217, 295 + i * 34, 222, 303 + i * 34, 210], 3);
      }
      stage.text([written[0], written[1], written[2]][level], 330, 250, 16);
      toys
        .filter((t) => !t.gone || Math.hypot(t.x - 158, t.y - 214) > 8)
        .forEach((t) => {
          if (!t.gone) drop(t.x, t.y, 1 + t.grow * 0.12);
        });
    },
  };
};
