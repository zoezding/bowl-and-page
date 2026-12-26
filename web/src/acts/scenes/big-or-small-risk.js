// Big or small risk. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

// the mouse's own outline, thrown on the wall
const mouseShade = (stage, m, x, y, s) => {
  stage.cut(m);
  if (!m.dark || m.darkOf !== m.canvas) {
    const c = document.createElement("canvas");
    c.width = m.canvas.width;
    c.height = m.canvas.height;
    const q = c.getContext("2d");
    q.drawImage(m.canvas, 0, 0);
    q.globalCompositeOperation = "source-in";
    q.fillStyle = "#8b97a6";
    q.fillRect(0, 0, c.width, c.height);
    m.dark = c;
    m.darkOf = m.canvas;
  }
  const w = 54 * s,
    h = 25 * s;
  stage.pen.save();
  stage.pen.globalAlpha = 0.82;
  stage.pen.drawImage(m.dark, x - w / 2, y - h * 0.96, w, h);
  stage.pen.restore();
};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const mouse = stage.part(
      [37.2, 88.6, 5.2],
      [46, 87.4, 5.8],
      [22, 106, 25, 97, 34, 91, 50, 88.6, 57, 92, 62, 104, 60, 106],
      [58, 98.6, 66, 98, 72, 94, 77, 96, 76, 100, 68, 104, 60, 105],
    ),
    d = stage.spring(0.45, 70, 13),
    met = {};
  let leg = 0;
  const word = () => {
    if (d.to > 0.8) {
      met.a = 1;
      stage.say(spoken[1]);
    } else if (d.to < 0.15) {
      met.b = 1;
      stage.say(spoken[2]);
    }
    if (met.a && met.b && !met.c) {
      met.c = 1;
      stage.later(() => stage.done(spoken[3]), stage.isStill() ? 0 : 2300);
    }
  };
  return {
    side: true,
    hot: () => true,
    down: () => true,
    move(x, y, dx) {
      d.to = stage.clamp(d.to + dx / 120, 0, 1);
      word();
    },
    next() {
      d.to = leg++ ? 0 : 1;
      word();
      return 2500;
    },
    draw() {
      const g = stage.pen,
        lx = stage.mix(34, 142, d.x),
        mx = 226,
        s = stage.mix(1.1, 4.6, stage.ease(d.x)),
        floor = 236;
      g.save();
      g.fillStyle = "#fbf3e2";
      g.globalAlpha = 0.75;
      g.beginPath();
      g.moveTo(lx + 14, 176);
      g.lineTo(400, 176 - 250 * stage.mix(0.36, 1.2, d.x));
      g.lineTo(400, 280);
      g.lineTo(lx + 14, 200);
      g.closePath();
      g.fill();
      g.restore();
      stage.line([0, floor, 400, floor], 3.6);
      mouseShade(stage, mouse, 318, floor, s);
      g.save();
      g.translate(mx, floor + 14);
      g.scale(-1, 1);
      g.restore();
      stage.shadow(mx, floor + 14, 36);
      stage.put(mouse, mx, floor + 14, { s: 1.35, ay: 1 });
      stage.shadow(lx, 262, 26);
      stage.crayon(
        (p) => {
          p.moveTo(lx - 14, 258);
          p.lineTo(lx + 14, 258);
          p.lineTo(lx + 6, 204);
          p.lineTo(lx - 6, 204);
          p.closePath();
        },
        "#7d8893",
        [lx - 14, 204, lx + 14, 258],
        { line: 3.2 },
      );
      g.save();
      g.translate(lx, 188);
      g.rotate(-0.12);
      stage.crayon(
        (p) => {
          p.moveTo(-18, -13);
          p.lineTo(16, -20);
          p.lineTo(16, 20);
          p.lineTo(-18, 13);
          p.closePath();
        },
        "#ee9544",
        [-18, -20, 16, 20],
        { line: 3.4 },
      );
      stage.crayon((p) => p.ellipse(16, 0, 6, 20, 0, 0, 7), "#f7dc84", [10, -20, 22, 20], {
        line: 3,
      });
      g.restore();
      const big = d.x > 0.6;
      stage.text(big ? written[0] : written[1], big ? 318 : 200, big ? 40 : 40, big ? 34 : 24, {
        colour: stage.INK,
        opacity: Math.min(1, Math.abs(d.x - 0.6) * 6),
      });
    },
  };
};
