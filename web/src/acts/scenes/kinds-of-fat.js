// Kinds of fat. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const cube = stage.part([12, 52, 26, 39, 64.4, 40, 64.4, 50, 62.4, 74, 52, 87.5, 12, 88]),
    a = stage.spring(0, 90, 13),
    N = 16,
    oil = Array.from({ length: N }, (_, i) => ({
      u: 58 + (i % 4) * 9,
      h: Math.floor(i / 4) * 5,
      v: 0,
      fall: false,
      x: 0,
      y: 0,
      vy: 0,
    }));
  let slip = 0,
    sv = 0,
    end = false;
  const at = (u, up) => {
    const c = Math.cos(a.x),
      s = Math.sin(a.x);
    return [200 + u * c + up * s, 172 + u * s - up * c];
  };
  return {
    grip: (x, y) => y > 96 && y < 236 && Math.abs(x - 200) > 50,
    hot: () => true,
    down: () => true,
    move(x, y, dx, dy) {
      a.to = stage.clamp(a.to + dy * Math.sign(x - 200) * 0.0052, -0.42, 0.42);
    },
    up() {},
    next() {
      a.to = 0.4;
      return end ? 0 : 2600;
    },
    tick(dt) {
      let b = false;
      oil.forEach((o, i) => {
        if (o.fall) {
          if (o.y < 262) {
            o.vy += 900 * dt;
            o.y = Math.min(262, o.y + o.vy * dt);
            b = true;
          }
          return;
        }
        const f = Math.sin(a.x) * 420;
        if (Math.abs(a.x) > 0.03) {
          o.v += (f - o.v * (2.2 + (i % 5) * 0.5)) * dt;
          o.u += o.v * dt;
          b = true;
        }
        if (Math.abs(o.u) > 162) {
          o.fall = true;
          [o.x, o.y] = at(o.u, 0);
          o.x += Math.sin(i * 4) * 6;
        }
      });
      if (Math.abs(a.x) > 0.34) {
        sv += (Math.sin(a.x) * 60 - sv * 3) * dt;
        slip = stage.clamp(slip + sv * dt, -30, 30);
      }
      if (oil.filter((o) => o.fall).length > 11 && !end) {
        end = true;
        stage.done(spoken[1]);
      }
      return b;
    },
    draw() {
      const g = stage.pen,
        c = Math.cos(a.x),
        s = Math.sin(a.x);
      stage.shadow(200, 264, 100);
      stage.crayon(
        (p) => {
          p.moveTo(200, 176);
          p.lineTo(232, 262);
          p.lineTo(168, 262);
          p.closePath();
        },
        "#a87650",
        [168, 176, 232, 262],
        { line: 3.4 },
      );
      g.save();
      g.translate(200, 172);
      g.rotate(a.x);
      stage.box(-170, 0, 340, 15, "#dbb077", { line: 3.4 });
      g.restore();
      const drop = oil.filter((o) => !o.fall);
      if (drop.length) {
        g.save();
        g.fillStyle = stage.INK;
        drop.forEach((o) => {
          const [x, y] = at(o.u, 6 + o.h * 0.9);
          g.beginPath();
          g.ellipse(x, y, 14, 10, a.x, 0, 7);
          g.fill();
        });
        g.fillStyle = "#c3d06a";
        drop.forEach((o) => {
          const [x, y] = at(o.u, 6 + o.h * 0.9);
          g.beginPath();
          g.ellipse(x, y, 11.2, 7.4, a.x, 0, 7);
          g.fill();
        });
        g.restore();
      }
      oil
        .filter((o) => o.fall && o.y < 262)
        .forEach((o) => stage.disc(o.x, o.y, 7, "#b9c95c", { line: 1.8 }));
      const wet = oil.filter((o) => o.fall && o.y >= 262);
      if (wet.length) {
        const m = Math.min(326, wet.reduce((z, o) => z + o.x, 0) / wet.length),
          w = 10 + wet.length * 3.4;
        stage.crayon(
          (p) => {
            p.moveTo(m - w, 266);
            p.quadraticCurveTo(m - w * 0.8, 257, m - w * 0.2, 260);
            p.quadraticCurveTo(m + w * 0.5, 254, m + w * 0.9, 262);
            p.quadraticCurveTo(m + w * 1.1, 271, m + w * 0.3, 270);
            p.quadraticCurveTo(m - w * 0.4, 275, m - w, 266);
            p.closePath();
          },
          "#b9c95c",
          [m - w, 254, m + w * 1.1, 275],
          { line: 2.6 },
        );
      }
      const [x, y] = at(-78 + slip, 53);
      stage.put(cube, x, y, { s: 2.1, r: a.x });
      stage.text(written[0], 60, 40, 17);
      stage.text(written[1], 340, 40, 17);
    },
  };
};
