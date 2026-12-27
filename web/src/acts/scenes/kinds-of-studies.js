// Kinds of studies. The words are in `content/sections/`, under `animation`.

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const A = stage.part([33.5, 78.5, 20.4]),
    B = stage.part([84, 78.5, 20.4]),
    C = [
      [106, 118],
      [294, 118],
    ],
    col = ["#ee9544", "#7fb3dc", "#a5bd4d"],
    P = Array.from({ length: 18 }, (_, i) => ({
      c: i % 3,
      x: stage.spring(200 + ((i * 47) % 60) - 30, 34, 9),
      y: stage.spring(150 + ((i * 31) % 70) - 20, 34, 9),
    })),
    coin = stage.spring(0, 30, 7);
  let st = 0;
  const seat = (side, i) => {
    const a = i * 2.4,
      r = 20 + Math.sqrt(i) * 17;
    return [C[side][0] + Math.cos(a) * r * 0.9, C[side][1] + 6 + Math.sin(a) * r * 0.82];
  };
  const send = (f) => {
    const n = [0, 0];
    P.forEach((p, i) => {
      const s = f(p, i),
        [x, y] = seat(s, n[s]++);
      p.x.to = x;
      p.y.to = y;
    });
  };
  const go = () => {
    if (st === 0) {
      st = 1;
      send((p, i) => (p.c === 0 ? 0 : p.c === 1 ? 1 : i % 2));
      stage.say(spoken[1]);
      return 2800;
    }
    if (st === 1) {
      st = 2;
      coin.to = 6;
      P.forEach((p, i) => {
        p.x.to = 200 + ((i * 47) % 50) - 25;
        p.y.to = 206 + ((i * 31) % 30) - 15;
      });
      stage.say(spoken[2]);
      stage.later(
        () => {
          send((p, i) => Math.floor(i / 3) % 2);
          stage.wake();
          stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 1100);
        },
        stage.isStill() ? 0 : 1000,
      );
      return 2600;
    }
    return 0;
  };
  return {
    tap: go,
    next: go,
    draw() {
      C.forEach(([x, y], i) => {
        stage.shadow(x, 232, 74);
        stage.disc(x, y, 92, i ? "#f7dc84" : "#bcd8ee", { gap: 10, line: 4.4 });
        stage.text(i ? written[1] : written[0], x, y - 70, 24);
      });
      stage.box(192, 88, 16, 44, "#c9d0d6", { line: 3 });
      if (st) stage.label(st === 1 ? written[2] : written[3], 200, 256, { size: 17 });
      if (st === 2 && coin.x < 5.9) {
        stage.pen.save();
        stage.pen.translate(200, 110 - Math.sin((coin.x / 6) * Math.PI) * 70);
        stage.pen.scale(1, Math.max(0.08, Math.abs(Math.cos(coin.x * 3))));
        stage.disc(0, 0, 19, "#f0c64a");
        stage.pen.restore();
      }
      P.slice()
        .sort((a, b) => a.y.x - b.y.x)
        .forEach((p) => {
          const x = p.x.x,
            y = p.y.x;
          stage.crayon(
            (q) => {
              q.moveTo(x - 9, y + 17);
              q.quadraticCurveTo(x - 8, y + 1, x, y + 1);
              q.quadraticCurveTo(x + 8, y + 1, x + 9, y + 17);
              q.closePath();
            },
            col[p.c],
            [x - 10, y, x + 10, y + 18],
            { gap: 4, line: 2.2 },
          );
          stage.disc(x, y - 4, 7, col[p.c], { line: 2.2 });
        });
    },
  };
};
