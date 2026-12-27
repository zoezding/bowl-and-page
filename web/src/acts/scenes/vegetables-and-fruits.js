// Vegetables and fruits. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = {
  mushrooms: "mushrooms",
  tomatoes: "tomatoes",
  berries: "berries",
  juice: "juice",
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const main = stage.part([2, 10, 106, 104]),
    near = stage.spring(0),
    ok = [];
  const add = (n, x, y, h, draw) =>
    stage.toy({
      n,
      x,
      y,
      r: h * 0.5,
      draw:
        draw || ((t) => stage.food(n, t.x, t.y, h * (1 + t.grow * 0.12), { r: t.grow * -0.08 })),
      drop: (t) => {
        if (Math.hypot(t.x - 128, t.y - 140) > 118) return false;
        if (n === "juice") {
          near.v += 5;
          t.back = 1;
          stage.say(spoken[3]);
          if (ok.length === 4) stage.done(spoken[5]);
          return false;
        }
        const q = ok.push(n) - 1;
        t.fix([40, 214, 60, 206][q], [62, 60, 232, 236][q]);
        stage.sparks(t.tx, t.ty, 26);
        stage.say(n === "potato" ? spoken[2] : spoken[1]);
        if (ok.length === 4 && toys[4].back) stage.done(spoken[4]);
        return true;
      },
    });
  const potato = (t) => {
    const g = stage.pen;
    g.save();
    g.translate(t.x, t.y);
    g.rotate(-0.3 + t.grow * 0.1);
    stage.crayon((p) => p.ellipse(0, 0, 31, 22, 0, 0, 7), "#c89a62", [-31, -22, 31, 22], {
      gap: 6,
      line: 3,
    });
    [
      [-12, -5],
      [8, 6],
      [14, -7],
      [-4, 9],
    ].forEach(([x, y]) => stage.line([x, y, x + 3, y + 1.5], 2.6));
    g.restore();
  };
  const toys = [
    add("mushrooms", 296, 46, 50),
    add("potato", 362, 96, 52, potato),
    add("berries", 292, 134, 50),
    add("tomatoes", 362, 186, 50),
    add("juice", 296, 226, 62),
  ];
  return {
    draw() {
      stage.shadow(128, 252, 92);
      stage.put(main, 128, 146, { s: 2, r: Math.sin(near.x) * 0.03 });
      toys
        .slice()
        .sort((a, b) => a.grow - b.grow)
        .forEach((t) => t.draw(t));
    },
    next: inTurn(stage, toys, () => [128, 140]),
  };
};
