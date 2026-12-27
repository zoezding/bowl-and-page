// Protein foods. The words are in `content/sections/`, under `animation`.
import { inTurn } from "../tools";

export const foods = {
  fish: "fish",
  beans: "beans-and-lentils",
  tofu: "tofu",
  yogurt: "yogurt-and-cheese",
  nuts: "nuts",
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const pan = stage.part([3, 20, 114, 106]),
    hit = stage.spring(0, 160, 9),
    names = {
      tofu: spoken[1],
      beans: spoken[2],
      nuts: spoken[3],
      yogurt: spoken[4],
      fish: spoken[5],
    },
    spots = [
      [104, 112],
      [170, 116],
      [96, 168],
      [168, 176],
      [134, 86],
    ];
  let n = 0;
  const add = (f, x, y, h) =>
    stage.toy({
      x,
      y,
      r: h * 0.5,
      z: stage.spring(1),
      h,
      f,
      drop: (t) => {
        if (Math.hypot(t.x - 134, t.y - 140) > 106) return false;
        const s = spots[n++];
        t.fix(s[0], s[1]);
        t.z.to = 0.62;
        hit.v += 3;
        stage.say(names[f]);
        if (n === 5) stage.done(spoken[6]);
        return true;
      },
    });
  const toys = [
    add("tofu", 316, 44, 46),
    add("beans", 368, 104, 56),
    add("nuts", 306, 128, 54),
    add("yogurt", 364, 180, 52),
    add("fish", 314, 232, 38),
  ];
  return {
    draw() {
      const a = Math.sin(hit.x) * 0.05;
      stage.shadow(134, 256, 90);
      stage.pen.save();
      stage.pen.translate(134, 142);
      stage.pen.rotate(a);
      stage.pen.translate(-134, -142);
      stage.put(pan, 144, 142, { s: 2.25 });
      toys.filter((t) => t.on).forEach((t) => stage.food(t.f, t.x, t.y, t.h * t.z.x));
      stage.pen.restore();
      toys
        .filter((t) => !t.on)
        .forEach((t) => stage.food(t.f, t.x, t.y, t.h * (1 + t.grow * 0.12)));
    },
    next: inTurn(stage, toys, () => [134, 140]),
  };
};
