// Eating foods together. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = { greens: "leafy-greens", chicken: "poultry", oil: "olive-oil" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const tail = stage.part([17, 86.5, 108, 101], [79, 36, 110, 88]),
    bowl = stage.part([15, 54, 82.6, 54, 81, 68, 74, 81, 66, 90.5, 36, 90.5, 24, 80, 16, 66]),
    top = [
      ["chicken", 0],
      ["greens", 1],
      ["oil", 2],
    ],
    speed = stage.spring(1, 30, 9),
    hop = stage.spring(0, 160, 9);
  let n = 0,
    x = 60,
    w = 0;
  const add = (f, px, h, words) =>
    stage.toy({
      x: px,
      y: 42,
      r: 30,
      f,
      h,
      drop: (t) => {
        if (t.y < 84) return false;
        t.fix(-99, -99);
        t.x = t.y = -99;
        t.i = n++;
        t.in = 1;
        hop.v += 5;
        speed.to = [1, 0.58, 0.3, 0.1][n];
        stage.say(words);
        if (n === 3) stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 1300);
        return true;
      },
    });
  const toys = [
    add("chicken", 76, 44, spoken[1]),
    add("greens", 176, 52, spoken[2]),
    add("oil", 276, 54, spoken[3]),
  ];
  return {
    tick(dt) {
      if (stage.isStill()) return false;
      w += dt * speed.x * 15;
      const v =
        n < 3 ? speed.x : x > 292 ? 1.3 : (x < 110 ? 0.5 : 0.1) * stage.clamp((290 - x) / 60, 0, 1);
      w += dt * (v - speed.x) * 15;
      x += dt * v * 230;
      if (x > 520) x = -130;
      return true;
    },
    next: inTurn(stage, toys, () => [200, 170]),
    draw() {
      const g = stage.pen,
        cx = stage.isStill() ? 200 : x,
        y = 236,
        gait = Math.sin(w) * 0.03,
        sq = 1 + Math.sin(w * 1.4) * 0.035;
      stage.line([0, 240, 400, 240], 3.2);
      for (let i = 0; i < 9; i++)
        stage.line(
          [(i * 71 + 20) % 400, 252 + (i % 2) * 9, ((i * 71 + 20) % 400) + 18, 252 + (i % 2) * 9],
          2,
          "#8f959c",
        );
      if (speed.x > 0.4 && !stage.isStill())
        for (let i = 0; i < 3; i++)
          stage.line(
            [cx - 108 - i * 6, 150 + i * 26, cx - 108 - i * 6 - 44 * speed.x, 150 + i * 26],
            3,
          );
      g.save();
      g.translate(cx, y);
      g.rotate(-0.1 * Math.max(0, speed.x - 0.3));
      g.scale(sq, 1);
      stage.put(tail, 9, 0, { s: 1.75, ay: 1 });
      g.translate(-22, -23);
      g.rotate(gait + Math.sin(hop.x) * 0.05);
      g.save();
      g.beginPath();
      g.rect(-90, -130, 180, 74);
      g.clip();
      stage.crayon(
        (p) => {
          p.moveTo(-52, -52);
          for (let i = 0; i < 6; i++)
            p.arc(-42 + i * 17, -62 - (2.5 - Math.abs(i - 2.5)) * 5, 12, Math.PI, 0);
          p.lineTo(54, -52);
          p.closePath();
        },
        "#ffffff",
        [-54, -90, 54, -52],
        { line: 2.8 },
      );
      toys
        .filter((t) => t.in)
        .forEach((t) =>
          stage.food(t.f, [-24, 26, 2][t.i], [-82, -84, -96][t.i], [34, 42, 34][t.i]),
        );
      g.restore();
      stage.put(bowl, 0, 0, { s: 1.75, ay: 1 });
      g.restore();
      toys.forEach((t) => {
        if (!t.in) {
          stage.food(t.f, t.x, t.y, t.h * (1 + t.grow * 0.12));
        }
      });
    },
  };
};
