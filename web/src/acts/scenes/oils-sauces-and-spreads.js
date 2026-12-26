// Oils, sauces and spreads. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = {};

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken) => {
  stage.say(spoken[0]);
  const knife = stage.part([56, 31, 113, 68]),
    dish = stage.part([55, 73, 108, 103]),
    marks = [],
    cells = new Set();
  let show = -1;
  const slice = new Path2D(
    "M70 96C52 60 92 44 132 50C176 42 212 58 200 94C196 106 190 110 190 122L192 214Q192 226 180 226L92 228Q80 228 80 216L82 124C82 112 74 108 70 96Z",
  );
  const rub = (x, y) => {
    x -= 50;
    y += 28;
    if (x < 74 || x > 200 || y < 56 || y > 224) return;
    marks.push([x, y]);
    if (marks.length > 260) marks.shift();
    cells.add(Math.floor((x - 74) / 25) + "," + Math.floor((y - 56) / 28));
    if (cells.size > 8 && cells.size < 20) stage.say(spoken[1]);
    if (cells.size > 21) stage.done(spoken[2]);
  };
  const t = stage.toy({ x: 292, y: 96, r: 58, drop: () => false });
  return {
    over: (o) => rub(o.x, o.y),
    tick() {
      if (show >= 0) {
        show++;
        const p = show / 110;
        t.auto = null;
        t.x = t.tx = 186 + Math.sin(p * 21) * 60;
        t.y = t.ty = stage.mix(44, 190, p);
        rub(t.x, t.y);
        if (p >= 1) {
          show = -1;
          t.home();
          if (!stage.isOver) {
            cells.size;
            stage.done(spoken[2]);
          }
        }
        return true;
      }
    },
    next() {
      if (show < 0) {
        if (stage.isStill()) {
          for (let i = 0; i < 160; i++)
            rub(186 + Math.sin(i / 7.6) * 60, stage.mix(44, 190, i / 160));
          return 200;
        }
        show = 0;
      }
      return 2600;
    },
    draw() {
      const g = stage.pen;
      stage.shadow(136, 240, 74);
      g.save();
      g.translate(7, 7);
      stage.crayon(slice, "#a87650", [50, 40, 214, 232], { line: 3.4 });
      g.restore();
      stage.crayon(slice, "#dbb077", [50, 40, 214, 232], { line: 3.6 });
      g.save();
      g.clip(slice);
      g.translate(135, 138);
      g.scale(0.86, 0.88);
      g.translate(-135, -138);
      g.fillStyle = "#fffdf8";
      g.fill(slice);
      g.clip(slice);
      g.lineCap = g.lineJoin = "round";
      [
        ["#f0c64a", 24, 0.9],
        ["#f7dc84", 9, 0.9],
      ].forEach(([c, w, o]) => {
        g.strokeStyle = c;
        g.lineWidth = w;
        g.globalAlpha = o;
        g.beginPath();
        marks.forEach(([x, y], i) =>
          i && Math.hypot(x - marks[i - 1][0], y - marks[i - 1][1]) < 60
            ? g.lineTo(x, y)
            : g.moveTo(x, y),
        );
        g.stroke();
      });
      g.restore();
      stage.put(dish, 316, 212, { s: 2.2 });
      stage.put(knife, t.x, t.y, { s: 2.1, r: t.grow * -0.12 });
    },
  };
};
