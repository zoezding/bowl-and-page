// % Daily Value. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const v = stage.spring(8, 90, 15),
    C = [142, 142],
    R = 96,
    r = 58,
    met = {};
  let show = 0;
  const word = () => {
    const q = Math.round(v.to);
    if (q <= 5) {
      met.a = 1;
      stage.say(spoken[1]);
    } else if (q >= 15) {
      met.b = 1;
      stage.say(spoken[3]);
    } else stage.say(spoken[2]);
    if (met.a && met.b && !met.c) {
      met.c = 1;
      stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 1700);
    }
  };
  const ring = (a, b, col, line) =>
    stage.crayon(
      (p) => {
        p.arc(C[0], C[1], R, a, b);
        p.arc(C[0], C[1], r, b, a, true);
        p.closePath();
      },
      col,
      [C[0] - R, C[1] - R, C[0] + R, C[1] + R],
      { gap: 8, line },
    );
  const ang = (q) => -Math.PI / 2 + (q / 30) * Math.PI * 1.9;
  return {
    grip: (x, y) => Math.hypot(x - C[0], y - C[1]) < 118,
    hot: () => true,
    down(x, y) {
      this.move(x, y);
      return true;
    },
    move(x, y) {
      let a = Math.atan2(y - C[1], x - C[0]) + Math.PI / 2;
      if (a < -0.15) a += 6.283;
      v.to = stage.clamp((a / (Math.PI * 1.9)) * 30, 1, 30);
      word();
    },
    next() {
      v.to = show++ ? 24 : 3;
      word();
      return 1700;
    },
    draw() {
      const g = stage.pen,
        q = Math.round(v.x),
        col = q <= 5 ? "#7fb3dc" : q >= 15 ? "#ee9544" : "#f0c64a";
      stage.shadow(C[0], 252, 78);
      ring(ang(0), ang(30), "#f3efe7", 3.4);
      ring(ang(0), ang(stage.clamp(v.x, 0.6, 30)), col, 3.4);
      [5, 15].forEach((m) => {
        const a = ang(m);
        stage.line(
          [
            C[0] + Math.cos(a) * (r - 5),
            C[1] + Math.sin(a) * (r - 5),
            C[0] + Math.cos(a) * (R + 12),
            C[1] + Math.sin(a) * (R + 12),
          ],
          3.4,
        );
        stage.text(m + "%", C[0] + Math.cos(a) * (R + 30), C[1] + Math.sin(a) * (R + 22), 16);
      });
      const a = ang(v.x);
      stage.disc(C[0] + Math.cos(a) * 77, C[1] + Math.sin(a) * 77, 16, "#fffdf8", { line: 3.2 });
      stage.text(q + "%", C[0], C[1] + 1, 38);
      [
        [written[0], q <= 5],
        [written[1], q > 5 && q < 15],
        [written[2], q >= 15],
      ].forEach(([t, on], i) => {
        stage.label(t, 326, 84 + i * 56, {
          background: on ? "#1e2b3a" : "#fffdf8",
          colour: on ? "#fffdf8" : stage.INK,
          size: 17,
        });
      });
    },
  };
};
