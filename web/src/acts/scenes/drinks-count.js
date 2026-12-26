// Drinks count. The words are in `content/sections/`, under `animation`.
import { fill } from "../tools";

export const foods = { nuts: "nuts", milk: "milk" };

/** @type {import("../stage").MakeScene} */
export const scene = (stage, spoken, written) => {
  stage.say(spoken[0]);
  const fill = [stage.spring(0, 26, 11), stage.spring(0, 26, 11)],
    cups = [98, 228],
    tag = stage.spring(0),
    tag2 = stage.spring(0);
  let pour = null;
  const add = (f, i, x, y, h) =>
    stage.toy({
      x,
      y,
      r: 44,
      f,
      h,
      i,
      tilt: stage.spring(0),
      drop: (t) => {
        if (t.y > 236 || t.x > 292) return false;
        t.fix(cups[i] + 34, 46);
        t.tilt.to = -1.9;
        fill[i].to = 1;
        pour = [i, 0];
        stage.later(
          () => {
            t.tilt.to = 0;
            t.go(t.hx, t.hy);
            (i ? tag2 : tag).to = 1;
            stage.sparks(cups[i], 118, 40);
            if (tag.to && tag2.to) stage.done(spoken[3]);
            else stage.say(i ? spoken[2] : spoken[1]);
          },
          stage.isStill() ? 0 : 1300,
        );
        return true;
      },
    });
  const milk = add("milk", 0, 344, 72, 96),
    nut = add("nuts", 1, 344, 202, 78),
    toys = [milk, nut];
  const cup = (x, f, col) => {
    const g = stage.pen,
      y0 = 124,
      y1 = 246,
      w = 46,
      top = stage.mix(218, 138, f),
      side = (y) => w - (11 * (y - y0)) / (y1 - y0);
    stage.shadow(x, 250, 46);
    stage.crayon(
      (p) => {
        p.moveTo(x - w, y0);
        p.lineTo(x + w, y0);
        p.lineTo(x + w - 11, y1);
        p.lineTo(x - w + 11, y1);
        p.closePath();
      },
      "#ffffff",
      [x - w, y0, x + w, y1],
      { line: 0 },
    );
    stage.crayon(
      (p) => {
        p.moveTo(x - side(top), top);
        p.quadraticCurveTo(x, top + 5, x + side(top), top);
        p.lineTo(x + side(y1), y1);
        p.lineTo(x - side(y1), y1);
        p.closePath();
      },
      col,
      [x - w, top, x + w, y1],
      { line: 2.4 },
    );
    g.strokeStyle = stage.INK;
    g.lineWidth = 3.6;
    g.lineJoin = "round";
    g.beginPath();
    g.moveTo(x - w, y0);
    g.lineTo(x - w + 11, y1);
    g.lineTo(x + w - 11, y1);
    g.lineTo(x + w, y0);
    g.stroke();
  };
  return {
    tick(dt) {
      if (pour) {
        pour[1] += dt;
        if (pour[1] > 1.1) pour = null;
        return true;
      }
    },
    draw() {
      cup(cups[0], fill[0].x, fill[0].x > 0.3 ? "#d9ac74" : "#8a5a3a");
      cup(cups[1], fill[1].x, fill[1].x > 0.3 ? "#d2b48c" : "#8a5a3a");
      if (pour) {
        const x = cups[pour[0]];
        stage.line([x + 4, 66, x + 2, 130, x, stage.mix(214, 140, fill[pour[0]].x)], 9, "#fffdf8");
        stage.line([x + 9, 66, x + 7, 136], 2);
        stage.line([x - 1, 70, x - 3, 136], 2);
      }
      stage.label(written[2], cups[0], 96, { opacity: tag.x });
      stage.label(written[3], cups[1], 96, { opacity: tag2.x });
      toys.forEach((t) => {
        stage.food(t.f, t.x, t.y, t.h * (1 + t.grow * 0.08), { r: t.tilt.x });
        if (!t.on || Math.abs(t.tilt.x) < 0.1)
          stage.text(t.f === "milk" ? written[0] : written[1], t.x, t.y + t.h * 0.5 + 13, 15);
      });
    },
    next() {
      const t = toys.find((q) => !q.on);
      if (!t) return 1600;
      stage.fly(t, cups[t.i] + 20, 70);
      return 3000;
    },
  };
};
