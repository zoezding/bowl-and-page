// Plant proteins. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const a = stage.part([
      7, 34, 52, 34, 53, 53, 60, 51, 67.4, 56, 67.4, 65, 60, 68.6, 55, 67, 56, 91, 7, 91,
    ]),
    b = stage.part([66.8, 33, 113, 33, 113, 90, 64, 90, 65, 69, 68, 67, 66.8, 54]),
    j = stage.spring(0, 160, 8);
  let on = false;
  const seat = [200 + 33, 146],
    t = stage.toy({
      x: 322,
      y: 88,
      r: 58,
      tilt: stage.spring(0.35),
      drop: (q) => {
        if (Math.hypot(q.x - seat[0], q.y - seat[1]) > 70) return false;
        q.fix(...seat);
        q.tilt.to = 0;
        on = true;
        stage.later(
          () => {
            j.v = 4;
            stage.sparks(188, 146, 60, 12);
            stage.done(spoken[1]);
          },
          stage.isStill() ? 0 : 260,
        );
        return true;
      },
    });
  return {
    next: () => (on ? 0 : stage.fly(t, ...seat)),
    draw() {
      const w = Math.sin(j.x) * 0.05;
      stage.shadow(170, 236, 110);
      stage.pen.save();
      stage.pen.translate(180, 146);
      stage.pen.rotate(w);
      stage.pen.translate(-180, -146);
      stage.put(b, t.x, t.y, { s: 2.1, r: t.tilt.x * (1 - t.grow * 0.5) });
      stage.put(a, seat[0] - (88.25 - 37.25) * 2.1 + 15, 147, { s: 2.1 });
      stage.pen.restore();
    },
  };
};
