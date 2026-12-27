// Sodium and potassium. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = {
  bread: "bread",
  greens: "leafy-greens",
  bananas: "bananas",
  beans: "beans-and-lentils",
  soy: "soy-sauce",
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const base = stage.part([46, 78, 74, 107]),
    tip = stage.spring(0, 44, 5),
    sum = [0, 0];
  let n = 0;
  const word = {
    soy: spoken[1],
    bread: spoken[2],
    bananas: spoken[3],
    beans: spoken[4],
    greens: spoken[5],
  };
  const add = (f, side, x, y, h, w) =>
    stage.toy({
      x,
      y,
      f,
      h,
      side,
      r: h * 0.5,
      drop: (t) => {
        if (t.y < 104) return false;
        const i = sum[side]++;
        t.fix(0, 0);
        t.u = side ? 52 + i * 46 : -70 - i * 58;
        t.x = t.tx = t.y = t.ty = -200;
        t.in = 1;
        w0[side] += w;
        tip.to = stage.clamp((w0[1] - w0[0]) * 0.09, -0.24, 0.24);
        stage.say(word[f]);
        if (++n === 5) stage.later(() => stage.done(spoken[6]), stage.isStill() ? 0 : 1200);
        return true;
      },
    });
  const w0 = [0, 0],
    toys = [
      add("soy", 0, 44, 44, 72, 1.5),
      add("bananas", 1, 128, 44, 58, 1),
      add("bread", 0, 212, 46, 48, 1.5),
      add("beans", 1, 292, 44, 56, 1),
      add("greens", 1, 362, 44, 54, 1),
    ];
  return {
    next: inTurn(stage, toys, (t) => (t.side ? [300, 160] : [100, 160])),
    draw() {
      const g = stage.pen;
      stage.shadow(200, 262, 60);
      stage.put(base, 200, 204, { s: 2, ay: 0 });
      g.save();
      g.translate(200, 200);
      g.rotate(tip.x);
      stage.box(-168, -8, 336, 16, "#dbb077", { line: 3.8, round: 6 });
      stage.text(written[0], -120, 25, 16);
      stage.text(written[1], 118, 25, 16);
      toys
        .filter((t) => t.in)
        .forEach((t) => stage.food(t.f, t.u, -9 - t.h * 0.48, t.h * (t.f === "soy" ? 0.98 : 0.84)));
      g.restore();
      toys
        .filter((t) => !t.in)
        .forEach((t) => stage.food(t.f, t.x, t.y, t.h * (1 + t.grow * 0.12)));
    },
  };
};
