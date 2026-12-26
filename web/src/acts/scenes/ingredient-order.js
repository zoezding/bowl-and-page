// Ingredient order. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const B = [
      stage.part([
        11, 96, 10, 70, 18, 44, 19, 37, 14, 26, 22, 24, 33, 23, 46, 23, 51, 26, 47, 38, 52, 48,
        56.4, 66, 54.6, 76, 52.6, 96,
      ]),
      stage.part([
        54, 96, 54, 76, 60, 60, 61, 57, 56, 46, 64, 47, 70, 45, 83.5, 46, 82, 51, 79, 58, 82.4, 64,
        85.4, 74, 83, 84, 83.6, 96,
      ]),
      stage.part([
        84, 96, 84, 84, 89, 76, 85.6, 63.6, 90, 65, 96, 62, 101, 65, 104.6, 63, 101, 75, 104, 80,
        107, 90, 105, 96,
      ]),
    ],
    shelf = stage.part([7, 94, 111, 104]),
    slot = [98, 206, 304],
    order = [2, 0, 1],
    settle = stage.spring(0, 160, 8);
  let end = false;
  const place = () => {
    order.forEach((b, i) => {
      if (toys[b] !== stage.held) toys[b].go(slot[i], toys[b].hy);
      toys[b].hx = slot[i];
    });
  };
  const check = () => {
    if (order.join() === "0,1,2" && !end) {
      end = true;
      settle.v = 5;
      stage.later(
        () => {
          stage.sparks(98, 96, 50);
          stage.done(spoken[3]);
        },
        stage.isStill() ? 0 : 450,
      );
    }
  };
  const toys = B.map((p, i) => {
    const h = (p.box[3] - p.box[1]) * 2,
      x = slot[order.indexOf(i)];
    return stage.toy({
      x,
      y: 224 - h / 2,
      r: Math.max(34, h * 0.42),
      p,
      i,
      drop: () => {
        place();
        check();
        return false;
      },
    });
  });
  const over = (t) => {
    const now = order.indexOf(t.i),
      to = slot.map((x, i) => [Math.abs(x - t.x), i]).sort((a, b) => a[0] - b[0])[0][1];
    if (to !== now) {
      order.splice(now, 1);
      order.splice(to, 0, t.i);
      place();
      stage.say([spoken[1], spoken[2]][+(order[0] === 0)]);
    }
  };
  return {
    over,
    next() {
      if (end) return 1300;
      const i = order.findIndex((b, q) => b !== q);
      const t = toys[i];
      over({ i, x: slot[i] });
      t.go(slot[i], t.hy);
      place();
      check();
      return 1000;
    },
    draw() {
      stage.pen.save();
      stage.pen.translate(0, Math.sin(settle.x) * 2);
      stage.shadow(200, 258, 150);
      stage.put(shelf, 200, 224, { s: 2.9, ay: 0.12, sy: 0.9 });
      toys.forEach((t) =>
        stage.put(t.p, t.x, t.y, { s: 2 * (1 + t.grow * 0.06), r: t.grow * -0.05 }),
      );
      stage.pen.restore();
      order.forEach((b, i) => {
        if (end) stage.text([written[0], written[1], written[2]][i], slot[i], 264, 16);
      });
    },
  };
};
