// The “High in” symbol. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = { meat: "meat", yogurt: "yogurt-and-cheese" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const cracker = stage.part([42, 66, 16.6]),
    handle = stage.part([88, 52, 110, 78]),
    items = [
      [74, written[0], spoken[1]],
      [204, written[1], spoken[2]],
      [326, written[2], spoken[3]],
    ],
    seen = {};
  const look = (t) => {
    const i = items.findIndex((q) => Math.hypot(t.x - 14 - q[0], t.y - 12 - 184) < 46);
    if (i >= 0 && !seen[i]) {
      seen[i] = 1;
      stage.say(items[i][2]);
      if (Object.keys(seen).length === 3)
        stage.later(() => stage.done(spoken[4]), stage.isStill() ? 0 : 1900);
    }
    return i;
  };
  const t = stage.toy({
    x: 330,
    y: 66,
    r: 56,
    drop: (q) => {
      q.hx = q.x;
      q.hy = q.y;
      look(q);
      return false;
    },
  });
  return {
    over: look,
    tick() {
      if (t.auto) look(t);
    },
    next() {
      const i = items.findIndex((q, v) => !seen[v]);
      if (i < 0) return 2100;
      const p = [items[i][0] + 14, 196];
      t.hx = p[0];
      t.hy = p[1];
      stage.fly(t, ...p);
      if (stage.isStill()) {
        t.x = p[0];
        t.y = p[1];
        look(t);
      }
      return 2300;
    },
    draw() {
      const g = stage.pen;
      stage.line([10, 240, 390, 240], 3.6);
      stage.crayon(
        (p) => {
          p.moveTo(112, 132);
          p.lineTo(130, 144);
          p.lineTo(130, 238);
          p.lineTo(112, 240);
          p.closePath();
        },
        "#a87650",
        [110, 130, 132, 240],
        { line: 3.4 },
      );
      stage.box(32, 132, 82, 108, "#d95b43", { line: 3.8 });
      stage.put(cracker, 73, 192, { s: 1.75 });
      stage.box(80, 138, 28, 20, "#ffffff", { line: 1.8, wash: "00", gap: 40 });
      stage.disc(87, 147, 3.4, "#ffffff", { line: 1.6 });
      stage.line([90, 150, 93, 154], 1.6);
      stage.line([97, 145, 104, 145], 2);
      stage.line([97, 150, 104, 150], 2);
      stage.food("yogurt", 204, 198, 84);
      stage.food("meat", 326, 202, 78);
      items.forEach((q) => stage.text(q[1], q[0], 258, 16));
      const cx = t.x - 14,
        cy = t.y - 12,
        i = items.findIndex((q) => Math.hypot(cx - q[0], cy - 184) < 46);
      g.save();
      g.translate(cx, cy);
      g.rotate(-0.78 + 0.78);
      stage.line([32, 34, 62, 66], 15);
      stage.line([33, 35, 61, 65], 9, "#a87650");
      g.beginPath();
      g.arc(0, 0, 50, 0, 7);
      g.fillStyle = "#c9d0d6";
      g.fill();
      g.lineWidth = 3.6;
      g.strokeStyle = stage.INK;
      g.stroke();
      g.beginPath();
      g.arc(0, 0, 42, 0, 7);
      g.fillStyle = "#fffdf8";
      g.fill();
      g.stroke();
      g.clip();
      if (i === 0) {
        g.fillStyle = stage.INK;
        g.fillRect(-40, -22, 80, 20);
        stage.text("High in", 0, -11, 15, { colour: "#fff" });
        stage.text("Sodium", 0, 12, 18);
      } else if (i > 0) {
        stage.text("No", 0, -11, 17);
        stage.text("symbol", 0, 10, 17);
      } else stage.text("?", 0, 2, 40, { colour: "#8f959c" });
      g.restore();
    },
  };
};
